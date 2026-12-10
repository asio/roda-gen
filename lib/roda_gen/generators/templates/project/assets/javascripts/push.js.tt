(() => {
  const toggle = document.getElementById('push-enable');
  if (!toggle) return;

  const urlBase64ToUint8Array = (value) => {
    const padding = '='.repeat((4 - (value.length % 4)) % 4);
    const base64  = (value + padding).replace(/-/g, '+').replace(/_/g, '/');
    const raw     = atob(base64);
    return Uint8Array.from(raw, (char) => char.charCodeAt(0));
  };

  // Form-encoded so route_csrf reads _csrf
  const postForm = (url, params) => fetch(url, {
    method:      'POST',
    headers:     { 'Content-Type': 'application/x-www-form-urlencoded' },
    credentials: 'same-origin',
    body:        new URLSearchParams(params).toString()
  });

  const enable = async () => {
    if (!('serviceWorker' in navigator) || !('PushManager' in window)) {
      toggle.textContent = toggle.getAttribute('data-unsupported');
      toggle.disabled = true;
      return;
    }
    try {
      const permission = await Notification.requestPermission();
      if (permission !== 'granted') return;
      const registration = await navigator.serviceWorker.register('/service-worker.js');
      const subscription = await registration.pushManager.subscribe({
        userVisibleOnly:      true,
        applicationServerKey: urlBase64ToUint8Array(toggle.getAttribute('data-vapid-key'))
      });
      const { endpoint, keys } = subscription.toJSON();
      await postForm('/push/subscribe', {
        _csrf:    toggle.getAttribute('data-csrf'),
        endpoint: endpoint,
        p256dh:   keys.p256dh,
        auth:     keys.auth
      });
      toggle.textContent = toggle.getAttribute('data-enabled-label');
      toggle.disabled = true;
    } catch (error) {
      console.error('[push]', error);
    }
  };

  toggle.addEventListener('click', enable);
})();
