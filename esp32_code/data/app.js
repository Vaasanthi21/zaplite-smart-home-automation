(function () {
  const apiKeyInput = document.getElementById('api-key');
  const saveKeyBtn = document.getElementById('save-key-btn');
  const channelsEl = document.getElementById('channels');
  const badgeEl = document.getElementById('conn-badge');
  const msgEl = document.getElementById('message');
  const ipEl = document.getElementById('meta-ip');
  const rssiEl = document.getElementById('meta-rssi');
  const uptimeEl = document.getElementById('meta-uptime');

  apiKeyInput.value = sessionStorage.getItem('zaplite_api_key') || '';

  saveKeyBtn.addEventListener('click', () => {
    sessionStorage.setItem('zaplite_api_key', apiKeyInput.value.trim());
    setMessage('API key saved for this session.');
    fetchStatus();
  });

  function setMessage(text, isError) {
    msgEl.textContent = text || '';
    msgEl.style.color = isError ? '#fca5a5' : '#94a3b8';
  }

  function formatUptime(ms) {
    const sec = Math.floor(ms / 1000);
    const hrs = Math.floor(sec / 3600);
    const mins = Math.floor((sec % 3600) / 60);
    return `${hrs}h ${mins}m ${sec % 60}s`;
  }

  function renderChannels(channels) {
    channelsEl.innerHTML = '';
    channels.forEach((ch) => {
      const card = document.createElement('article');
      card.className = 'card';
      card.innerHTML = `
        <div class="channel-title">
          <strong>${ch.name} (CH ${ch.id})</strong>
          <span class="badge ${ch.state ? 'badge-online' : 'badge-offline'}">
            ${ch.state ? 'ON' : 'OFF'}
          </span>
        </div>
        <div class="hint">GPIO ${ch.pin}</div>
        <div class="channel-actions">
          <button class="btn-on" data-id="${ch.id}" data-action="on">ON</button>
          <button class="btn-off" data-id="${ch.id}" data-action="off">OFF</button>
          <button class="btn-toggle" data-id="${ch.id}" data-action="toggle">Toggle</button>
        </div>
      `;
      channelsEl.appendChild(card);
    });

    channelsEl.querySelectorAll('button[data-id]').forEach((btn) => {
      btn.addEventListener('click', () => sendCommand(btn.dataset.id, btn.dataset.action));
    });
  }

  async function sendCommand(id, action) {
    const key = sessionStorage.getItem('zaplite_api_key') || '';
    try {
      const res = await fetch(`/relay/${id}/${action}`, {
        method: 'POST',
        headers: { 'X-API-Key': key },
      });
      if (res.status === 401) {
        setMessage('Unauthorized: enter the valid X-API-Key above.', true);
        return;
      }
      if (!res.ok) {
        setMessage(`Command failed (HTTP ${res.status}).`, true);
        return;
      }
      setMessage(`Channel ${id} -> ${action.toUpperCase()} OK`);
      await fetchStatus();
    } catch {
      setMessage('Device unreachable.', true);
    }
  }

  async function fetchStatus() {
    try {
      const res = await fetch('/status');
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const data = await res.json();
      badgeEl.textContent = 'Online';
      badgeEl.className = 'badge badge-online';
      ipEl.textContent = `IP: ${data.ip}`;
      rssiEl.textContent = `RSSI: ${data.rssi} dBm`;
      uptimeEl.textContent = `Uptime: ${formatUptime(data.uptime_ms || 0)}`;
      renderChannels(data.channels || []);
    } catch {
      badgeEl.textContent = 'Offline';
      badgeEl.className = 'badge badge-offline';
    }
  }

  fetchStatus();
  setInterval(fetchStatus, 3000);
})();
