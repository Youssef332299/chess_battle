const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const admin = require('firebase-admin');

admin.initializeApp();

exports.sendUserNotification = onDocumentCreated(
  'users/{uid}/notifications/{notificationId}',
  async (event) => {
    const data = event.data?.data();
    if (!data) return;
    const uid = event.params.uid;
    const userSnap = await admin.firestore().collection('users').doc(uid).get();
    const token = userSnap.get('fcmToken');
    if (!token) {
      console.log(`No FCM token registered for user ${uid}`);
      return;
    }

    const message = {
      token,
      notification: {
        title: String(data.title || 'Chess Battle'),
        body: String(data.body || 'لديك إشعار جديد'),
      },
      data: {
        type: String(data.type || ''),
        tournamentId: String(data.tournamentId || ''),
      },
      android: { priority: 'high' },
    };

    try {
      await admin.messaging().send(message);
    } catch (error) {
      console.error('FCM send failed', error);
    }
  }
);
