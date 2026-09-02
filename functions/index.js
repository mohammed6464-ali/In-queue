const { onDocumentCreated, onDocumentDeleted } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

const db = getFirestore();

async function getRestaurantName(restaurantId) {
  const snap = await db.collection('restaurants').doc(restaurantId).get();
  if (!snap.exists) return 'المطعم';
  return snap.data().name || 'المطعم';
}

async function getUserFcmTokens(userId) {
  const snap = await db
    .collection('users')
    .doc(userId)
    .collection('fcmTokens')
    .get();

  return snap.docs.map((doc) => doc.data().token).filter(Boolean);
}

async function acquireNotificationEvent(userId, eventId, type) {
  const ref = db
    .collection('users')
    .doc(userId)
    .collection('notificationEvents')
    .doc(eventId);

  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (snap.exists) return false;
    tx.set(ref, {
      type,
      sentAt: FieldValue.serverTimestamp(),
    });
    return true;
  });
}

async function acquireMemberFlag(memberRef, flag) {
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(memberRef);
    if (!snap.exists) return false;

    const flags = snap.data().notificationFlags || {};
    if (flags[flag]) return false;

    tx.update(memberRef, {
      [`notificationFlags.${flag}`]: true,
    });
    return true;
  });
}

async function removeInvalidToken(userId, token) {
  const snap = await db
    .collection('users')
    .doc(userId)
    .collection('fcmTokens')
    .where('token', '==', token)
    .get();

  await Promise.all(snap.docs.map((doc) => doc.ref.delete()));
}

function buildData(type, restaurantId, memberId, userId, extra = {}) {
  return {
    type,
    restaurantId,
    memberId,
    queueId: restaurantId,
    userId,
    click_action: 'FLUTTER_NOTIFICATION_CLICK',
    ...extra,
  };
}

async function saveInboxNotification(userId, payload) {
  const {
    type,
    title,
    body,
    restaurantId = '',
    memberId = '',
    extra = {},
  } = payload;

  const doc = {
    type,
    title,
    body,
    restaurantId,
    memberId,
    read: false,
    createdAt: FieldValue.serverTimestamp(),
  };

  Object.keys(extra).forEach((key) => {
    if (extra[key] !== undefined && extra[key] !== null && extra[key] !== '') {
      doc[key] = extra[key];
    }
  });

  await db.collection('users').doc(userId).collection('notifications').add(doc);
}

async function sendPush(userId, message) {
  const notification = message.notification || {};
  const data = message.data || {};

  await saveInboxNotification(userId, {
    type: data.type || 'general',
    title: notification.title || '',
    body: notification.body || '',
    restaurantId: data.restaurantId || '',
    memberId: data.memberId || '',
    extra: {
      position: data.position || null,
    },
  }).catch((error) => {
    console.error(`Failed to save inbox notification for ${userId}:`, error);
  });

  const tokens = await getUserFcmTokens(userId);
  if (!tokens.length) {
    console.log(`No FCM tokens for user ${userId}`);
    return;
  }

  const messaging = getMessaging();

  await Promise.all(
    tokens.map(async (token) => {
      try {
        await messaging.send({
          ...message,
          token,
        });
      } catch (error) {
        const code = error && error.code ? error.code : '';
        if (
          code === 'messaging/registration-token-not-registered' ||
          code === 'messaging/invalid-registration-token'
        ) {
          await removeInvalidToken(userId, token);
        }
        console.error(`FCM send error for user ${userId}:`, error);
      }
    }),
  );
}

async function getMemberPosition(restaurantId, memberId) {
  const membersSnap = await db
    .collection('restaurants')
    .doc(restaurantId)
    .collection('members')
    .orderBy('joinedAt')
    .get();

  let position = membersSnap.size;
  membersSnap.docs.forEach((doc, index) => {
    if (doc.id === memberId) {
      position = index + 1;
    }
  });

  return position;
}

async function evaluateQueuePositions(restaurantId) {
  const restaurantName = await getRestaurantName(restaurantId);
  const membersSnap = await db
    .collection('restaurants')
    .doc(restaurantId)
    .collection('members')
    .orderBy('joinedAt')
    .get();

  for (let index = 0; index < membersSnap.docs.length; index += 1) {
    const doc = membersSnap.docs[index];
    const data = doc.data();
    const userId = data.userId;
    if (!userId) continue;

    const position = index + 1;
    const ahead = index;
    const memberRef = doc.ref;

    if (ahead === 2) {
      const acquired = await acquireMemberFlag(memberRef, 'nearTurn');
      if (acquired) {
        await sendPush(userId, {
          notification: {
            title: 'دورك اقترب ⏳',
            body: `استعد، لم يتبقَ أمامك سوى شخصين في طابور ${restaurantName}.`,
          },
          data: buildData('queue_near_turn', restaurantId, doc.id, userId),
          android: {
            priority: 'high',
            notification: {
              channelId: 'queue_updates',
              priority: 'high',
            },
          },
        });
      }
    }

    if (position === 1) {
      const acquired = await acquireMemberFlag(memberRef, 'turn');
      if (acquired) {
        await sendPush(userId, {
          notification: {
            title: 'حان دورك الآن 🔔',
            body: `حان دورك في ${restaurantName}، يرجى التوجه للمطعم الآن.`,
          },
          data: buildData('queue_turn', restaurantId, doc.id, userId),
          android: {
            priority: 'high',
            notification: {
              channelId: 'queue_turn',
              priority: 'high',
              defaultSound: true,
              defaultVibrateTimings: true,
            },
          },
        });
      }
    }
  }
}

exports.onQueueMemberCreated = onDocumentCreated(
  'restaurants/{restaurantId}/members/{memberId}',
  async (event) => {
    const { restaurantId, memberId } = event.params;
    const data = event.data.data();
    if (!data) return;

    const userId = data.userId;
    if (!userId) return;

    const memberRef = db
      .collection('restaurants')
      .doc(restaurantId)
      .collection('members')
      .doc(memberId);

    const acquired = await acquireMemberFlag(memberRef, 'joined');
    if (!acquired) return;

    const restaurantName = await getRestaurantName(restaurantId);
    const position = await getMemberPosition(restaurantId, memberId);

    await sendPush(userId, {
      notification: {
        title: 'تم الانضمام للطابور ✅',
        body: `تم تسجيلك بنجاح في طابور ${restaurantName}. ترتيبك الحالي رقم ${position}.`,
      },
      data: buildData('queue_joined', restaurantId, memberId, userId, {
        position: String(position),
      }),
      android: {
        priority: 'high',
        notification: {
          channelId: 'queue_updates',
          priority: 'high',
        },
      },
    });

    await evaluateQueuePositions(restaurantId);
  },
);

exports.onQueueMemberDeleted = onDocumentDeleted(
  'restaurants/{restaurantId}/members/{memberId}',
  async (event) => {
    const { restaurantId, memberId } = event.params;
    const data = event.data.data();
    if (!data) return;

    const userId = data.userId;
    if (!userId) return;

    const restaurantName = await getRestaurantName(restaurantId);
    const leftBy = data.leftBy || '';
    const orderSnap = await db
      .collection('users')
      .doc(userId)
      .collection('orders')
      .doc(restaurantId)
      .get();

    let type;
    let title;
    let body;

    if (orderSnap.exists) {
      type = 'queue_accepted';
      title = 'تم قبولك ✅';
      body = `تم قبول دورك من مطعم ${restaurantName}.`;
    } else if (leftBy === 'user') {
      type = 'queue_cancelled';
      title = 'تم إلغاء دورك';
      body = `تم إلغاء حجزك في طابور ${restaurantName}.`;
    } else if (leftBy === 'restaurant') {
      type = 'queue_removed';
      title = 'تم إنهاء دورك';
      const reason = data.removalReason;
      body = reason
        ? `تم إخراجك من طابور ${restaurantName} بسبب ${reason}.`
        : `تم إخراجك من طابور ${restaurantName}.`;
    } else {
      type = 'queue_removed';
      title = 'تم إنهاء دورك';
      body = `تم إخراجك من طابور ${restaurantName}.`;
    }

    const eventId = `${type}_${restaurantId}_${memberId}`;
    const acquired = await acquireNotificationEvent(userId, eventId, type);
    if (!acquired) return;

    await sendPush(userId, {
      notification: { title, body },
      data: buildData(type, restaurantId, memberId, userId),
      android: {
        priority: 'high',
        notification: {
          channelId: 'queue_updates',
          priority: 'high',
        },
      },
    });

    await evaluateQueuePositions(restaurantId);
  },
);
