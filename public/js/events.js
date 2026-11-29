let stale = false;
const source = new EventSource('/events');
source.onopen = () => {
  if (stale) location.reload();
};
source.onerror = () => {
  stale = true;
  // CLOSED: the server answered with an error (invalid config). Show the error page.
  if (source.readyState === EventSource.CLOSED) location.reload();
};
source.onmessage = (event) => {
  const values = JSON.parse(event.data);
  for (const [id, value] of Object.entries(values)) {
    for (const el of document.querySelectorAll(`[data-metric="${id}"]`)) {
      el.textContent = value === null ? 'N/A' : `${value.toFixed(1)} ${el.dataset.unit}`;
    }
  }
  document.dispatchEvent(new CustomEvent('pulsedeck:values', { detail: values }));
};
source.addEventListener('style', (event) => {
  const links = document.querySelectorAll('link[data-stylesheet]');
  const current = links[links.length - 1];
  if (!current) return;
  const href = `/stylesheet.css?v=${encodeURIComponent(event.data)}`;
  if (current.getAttribute('href') === href) return;
  // The new link is added next to the old one. The old one is removed after the new one has loaded, so the page never has no style.
  const next = current.cloneNode();
  next.setAttribute('href', href);
  next.addEventListener('load', () => {
    for (const link of document.querySelectorAll('link[data-stylesheet]')) {
      if (link !== next) link.remove();
    }
    document.dispatchEvent(new CustomEvent('pulsedeck:style'));
  });
  next.addEventListener('error', () => next.remove());
  current.after(next);
});
