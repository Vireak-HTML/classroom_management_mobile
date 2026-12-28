// The browser starts this when the server has news, also when the portal is closed. It lies in a
// folder of its own, so it never gets in the way of the portal's own files.
self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('push', (event) => {
  const news = event.data ? event.data.json() : {};
  event.waitUntil((async () => {
    // Open tabs update their numbers.
    for (const tab of await portalTabs()) tab.postMessage('news');
    await self.registration.showNotification(news.title || 'ClassMaster', {
      body: news.body || '',
      icon: '../icons/Icon-192.png',
    });
  })());
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil((async () => {
    const [tab] = await portalTabs();
    await (tab ? tab.focus() : self.clients.openWindow('../'));
  })());
});

const portalTabs = () => self.clients.matchAll({ type: 'window', includeUncontrolled: true });
