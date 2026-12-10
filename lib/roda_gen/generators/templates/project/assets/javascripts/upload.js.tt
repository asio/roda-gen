(() => {
  const zones = document.querySelectorAll('[data-upload-zone]');
  if (!zones.length) return;

  // XMLHttpRequest, not fetch: upload progress events have no fetch equivalent
  const send = (url, csrf, file, relativePath, onProgress) => new Promise((resolve, reject) => {
    const body = new FormData();
    body.append('file', file, file.name);
    if (relativePath) body.append('relative_path', relativePath);
    body.append('_csrf', csrf);

    const xhr = new XMLHttpRequest();
    xhr.open('POST', url);
    xhr.setRequestHeader('Accept', 'application/json');
    xhr.upload.addEventListener('progress', (event) => {
      if (event.lengthComputable) onProgress(event.loaded, event.total);
    });
    xhr.addEventListener('load', () => {
      if (xhr.status >= 200 && xhr.status < 300) {
        // A throw here would settle nothing and leave the submit buttons disabled,
        // a proxy can hand back a 2xx HTML page
        try {
          resolve(JSON.parse(xhr.responseText));
        } catch {
          reject(xhr.status);
        }
      } else {
        reject(xhr.status);
      }
    });
    xhr.addEventListener('error', () => reject(0));
    xhr.send(body);
  });

  // webkitGetAsEntry is the only name every browser ships (the File System Access API
  // has no Firefox support), do not rename it. An item with no entry is taken as a loose file
  const collect = async (transfer) => {
    const pending = [];
    for (const item of transfer.items || []) {
      const entry = typeof item.webkitGetAsEntry === 'function' ? item.webkitGetAsEntry() : null;
      if (entry) {
        pending.push(walk(entry));
      } else if (item.kind === 'file' && item.getAsFile()) {
        pending.push([{ file: item.getAsFile(), path: '' }]);
      }
    }
    if (!pending.length) {
      return [...transfer.files].map((file) => ({ file: file, path: '' }));
    }
    return (await Promise.all(pending)).flat();
  };

  const walk = async (entry) => {
    if (entry.isFile) {
      const file = await new Promise((resolve, reject) => entry.file(resolve, reject));
      // A loose file's fullPath is just "/<name>", so no path is kept for it
      const path = entry.fullPath.replace(/^\//, '');
      return [{ file: file, path: path === file.name ? '' : path }];
    }
    if (entry.isDirectory) {
      const children = await readAll(entry.createReader());
      return (await Promise.all(children.map(walk))).flat();
    }
    return [];
  };

  // readEntries returns at most 100 entries per call and an empty batch once exhausted
  const readAll = (reader) => new Promise((resolve, reject) => {
    const all = [];
    const next = () => {
      reader.readEntries((batch) => {
        if (!batch.length) return resolve(all);
        all.push(...batch);
        next();
      }, reject);
    };
    next();
  });

  const setup = (zone) => {
    const form     = zone.closest('form');
    const url      = zone.getAttribute('data-url');
    const csrf     = zone.getAttribute('data-csrf');
    const maxSize  = parseInt(zone.getAttribute('data-max-size'), 10);
    const maxFiles = parseInt(zone.getAttribute('data-max-files'), 10);
    const list     = zone.querySelector('[data-upload-list]');
    const message  = zone.querySelector('[data-upload-message]');
    let inFlight = 0;

    // Hidden in markup so a no-JS visitor only sees the <noscript> input
    zone.removeAttribute('hidden');

    const setBusy = (busy) => {
      for (const button of form.querySelectorAll('button[type="submit"], input[type="submit"]')) {
        button.disabled = busy;
      }
    };

    const warn = (text) => {
      message.textContent = text;
      message.removeAttribute('hidden');
    };

    // Progress goes through the value attribute, not the property, so CSS and the browser specs can observe it
    const row = (name) => {
      const item = document.createElement('li');
      item.className = 'flex items-center gap-3';
      const label = document.createElement('span');
      label.className   = 'flex-1 truncate text-sm';
      label.textContent = name;
      const progress = document.createElement('progress');
      progress.className = 'progress progress-primary w-40';
      progress.setAttribute('max', '100');
      progress.setAttribute('value', '0');
      const status = document.createElement('span');
      status.className = 'w-28 text-right text-sm';
      item.appendChild(label);
      item.appendChild(progress);
      item.appendChild(status);
      list.appendChild(item);
      return { progress: progress, status: status };
    };

    const fail = (ui, text) => {
      ui.progress.classList.remove('progress-primary');
      ui.progress.classList.add('progress-error');
      ui.status.classList.add('text-error');
      ui.status.textContent = text;
    };

    const upload = async (file, path) => {
      const ui = row(path || file.name);
      if (file.size > maxSize) {
        fail(ui, zone.getAttribute('data-too-large'));
        return;
      }
      inFlight += 1;
      setBusy(true);
      try {
        const json = await send(url, csrf, file, path, (loaded, total) => {
          ui.progress.setAttribute('value', String(Math.round((loaded / total) * 100)));
        });
        ui.progress.setAttribute('value', '100');
        ui.status.textContent = zone.getAttribute('data-done');
        const hidden = document.createElement('input');
        hidden.type  = 'hidden';
        hidden.name  = 'files[]';
        hidden.value = JSON.stringify(json);
        form.appendChild(hidden);
      } catch (status) {
        fail(ui, zone.getAttribute(status === 413 ? 'data-too-large' : 'data-failed'));
      } finally {
        inFlight -= 1;
        if (!inFlight) setBusy(false);
      }
    };

    const accept = (entries) => {
      message.setAttribute('hidden', '');
      if (entries.length > maxFiles) {
        warn(zone.getAttribute('data-too-many'));
        return;
      }
      for (const entry of entries) upload(entry.file, entry.path);
    };

    zone.addEventListener('dragover', (event) => {
      event.preventDefault();
      zone.classList.add('border-primary');
    });
    zone.addEventListener('dragleave', () => {
      zone.classList.remove('border-primary');
    });
    zone.addEventListener('drop', (event) => {
      event.preventDefault();
      zone.classList.remove('border-primary');
      collect(event.dataTransfer).then(accept);
    });

    for (const input of zone.querySelectorAll('input[type="file"]')) {
      input.addEventListener('change', (event) => {
        const picked = [...event.target.files].map((file) => (
          { file: file, path: file.webkitRelativePath || '' }
        ));
        event.target.value = '';
        accept(picked);
      });
    }
  };

  for (const zone of zones) setup(zone);
})();
