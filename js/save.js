// IndexedDB store for the save. Stores and returns strings; never interprets them.
// Each write moves the current save to "prev" and writes the new one in a single
// transaction, so a crash can never leave neither copy. localStorage is a fallback.

const DB = 'pixel-garden'
const STORE = 'kv'
const KEY = 'save/v1'
const PREV = 'save/v1.prev'

function open() {
  return new Promise((resolve, reject) => {
    const req = indexedDB.open(DB, 1)
    req.onupgradeneeded = () => req.result.createObjectStore(STORE)
    req.onsuccess = () => resolve(req.result)
    req.onerror = () => reject(req.error)
  })
}

function get(store, key) {
  return new Promise((resolve, reject) => {
    const r = store.get(key)
    r.onsuccess = () => resolve(r.result)
    r.onerror = () => reject(r.error)
  })
}

/** Saves newest first: IndexedDB, previous copy, then localStorage. */
export async function load() {
  const found = []
  try {
    const db = await open()
    const store = db.transaction(STORE, 'readonly').objectStore(STORE)
    for (const k of [KEY, PREV]) {
      const v = await get(store, k)
      if (typeof v === 'string') found.push(v)
    }
  } catch (e) {
    console.warn('IndexedDB load failed', e)
  }
  try {
    const v = localStorage.getItem(KEY)
    if (v) found.push(v)
  } catch (e) {}
  return found
}

export async function save(json) {
  try { localStorage.setItem(KEY, json) } catch (e) {}
  try {
    const db = await open()
    const tx = db.transaction(STORE, 'readwrite')
    const store = tx.objectStore(STORE)
    const cur = store.get(KEY)
    cur.onsuccess = () => {
      if (typeof cur.result === 'string') store.put(cur.result, PREV)
      store.put(json, KEY)
    }
    await new Promise((resolve, reject) => {
      tx.oncomplete = resolve
      tx.onerror = () => reject(tx.error)
      tx.onabort = () => reject(tx.error)
    })
  } catch (e) {
    console.warn('IndexedDB save failed', e)
  }
}

export function requestPersistence() {
  if (navigator.storage && navigator.storage.persist) navigator.storage.persist().catch(() => {})
}
