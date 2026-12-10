---
---
const CACHE_NAME = 'secquoia-{{ site.time | date: "%Y%m%d%H%M%S" }}';
const CACHEABLE_DESTINATIONS = new Set(['style', 'script', 'image', 'font', 'document']);
const urlsToCache = [
  '{{ "/" | relative_url }}',
  '{{ "/assets/css/main.css" | relative_url }}',
  '{{ "/assets/js/main.js" | relative_url }}',
  '{{ "/assets/js/jquery.min.js" | relative_url }}',
  '{{ "/assets/js/util.js" | relative_url }}',
  '{{ "/assets/js/skel.min.js" | relative_url }}',
  '{{ "/assets/js/jquery.scrolly.min.js" | relative_url }}',
  '{{ "/assets/js/jquery.scrollex.min.js" | relative_url }}',
  '{{ "/assets/images/group2025.webp" | relative_url }}'
];

// Install event - cache resources
self.addEventListener('install', function(event) {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then(function(cache) {
        return cache.addAll(urlsToCache);
      })
      .then(function() {
        // Activate immediately
        return self.skipWaiting();
      })
  );
});

// Fetch event - network first, fall back to cache
self.addEventListener('fetch', function(event) {
  if (event.request.method !== 'GET') {
    return;
  }

  const requestUrl = new URL(event.request.url);
  const isHttpRequest = requestUrl.protocol === 'http:' || requestUrl.protocol === 'https:';
  if (!isHttpRequest) {
    return;
  }

  const isSameOrigin = requestUrl.origin === self.location.origin;
  const shouldCache = isSameOrigin && CACHEABLE_DESTINATIONS.has(event.request.destination);
  if (!shouldCache) {
    return;
  }

  event.respondWith(
    fetch(event.request)
      .then(function(response) {
        // Clone the response
        const responseToCache = response.clone();

        // Only cache successful responses (200-299 status codes)
        if (response.ok && shouldCache) {
          // Use waitUntil to ensure cache operation completes
          event.waitUntil(
            caches.open(CACHE_NAME)
              .then(function(cache) {
                return cache.put(event.request, responseToCache);
              })
              .catch(function(error) {
                // Log caching errors for debugging
                console.warn('Failed to cache:', event.request.url, error);
              })
          );
        }

        return response;
      })
      .catch(function() {
        // If network fails, try cache
        return caches.match(event.request).then(function(cachedResponse) {
          return cachedResponse || Response.error();
        });
      })
  );
});

// Activate event - clean up old caches
self.addEventListener('activate', function(event) {
  event.waitUntil(
    caches.keys().then(function(cacheNames) {
      return Promise.all(
        cacheNames.map(function(cacheName) {
          if (cacheName !== CACHE_NAME) {
            return caches.delete(cacheName);
          }
        })
      );
    }).then(function() {
      // Take control immediately
      return self.clients.claim();
    })
  );
});
