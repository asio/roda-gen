// Every row is a POST <form> carrying the page's data-csrf token, no inline handlers so CSP stays clean
(() => {
  const hidden = (name, value) => {
    const input = document.createElement('input');
    input.type  = 'hidden';
    input.name  = name;
    input.value = String(value);
    return input;
  };

  const renderRows = (list, action, csrf, rows) => {
    list.textContent = '';
    if (!rows.length) {
      const empty = document.createElement('li');
      empty.className   = 'opacity-60 px-2 py-1';
      empty.textContent = list.getAttribute('data-empty') || '';
      list.appendChild(empty);
      return;
    }
    for (const row of rows) {
      const form = document.createElement('form');
      form.method = 'post';
      form.action = action;
      form.appendChild(hidden('_csrf', csrf));
      form.appendChild(hidden('account_id', row.id));
      const button = document.createElement('button');
      button.type        = 'submit';
      button.className   = 'btn btn-ghost btn-sm btn-block justify-start font-normal';
      button.textContent = row.name ? `${row.email} — ${row.name}` : row.email;
      form.appendChild(button);
      const item = document.createElement('li');
      item.appendChild(form);
      list.appendChild(item);
    }
  };

  const fetchRows = async (url) => {
    try {
      const resp = await fetch(url, { headers: { Accept: 'application/json' }, credentials: 'same-origin' });
      return resp.ok ? await resp.json() : [];
    } catch {
      return [];
    }
  };

  const init = () => {
    const search  = document.getElementById('admin-impersonate-search');
    const results = document.getElementById('admin-impersonate-results');
    if (search && results) {
      const csrf = search.getAttribute('data-csrf');
      let timer;
      search.addEventListener('input', () => {
        clearTimeout(timer);
        const query = search.value.trim();
        timer = setTimeout(async () => {
          if (!query) {
            results.textContent = '';
            return;
          }
          const rows = await fetchRows(`/admin/accounts/search?q=${encodeURIComponent(query)}`);
          renderRows(results, '/admin/impersonate', csrf, rows);
        }, 200);
      });
    }

    document.addEventListener('click', (event) => {
      const opener = event.target.closest?.('[data-admin-open]');
      if (!opener) return;
      const key    = opener.getAttribute('data-admin-open');
      const dialog = document.getElementById(`admin-${key}-dialog`);
      if (typeof dialog?.showModal !== 'function') return;
      event.preventDefault();
      if (key === 'locked') {
        // The dialog opens at once, the rows land when the fetch does
        const lockedList = document.getElementById('admin-locked-results');
        fetchRows('/admin/accounts/locked').then((rows) => {
          renderRows(lockedList, '/admin/accounts/unlock', lockedList.getAttribute('data-csrf'), rows);
        });
      }
      dialog.showModal();
    });
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
