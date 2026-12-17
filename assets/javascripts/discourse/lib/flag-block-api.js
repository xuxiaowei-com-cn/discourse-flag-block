import { ajax } from "discourse/lib/ajax";

const COLLECTION_BY_KIND = {
  user: "blocked_users",
  topic: "blocked_topics",
  post: "blocked_posts",
};

const BASE_PATH = "/flag-block/api/v1";

function collectionFor(kind) {
  const collection = COLLECTION_BY_KIND[kind];
  if (!collection) {
    throw new Error(`Unknown flag block kind: ${kind}`);
  }
  return collection;
}

export function fetchFlagBlocked(kind, page = 1, perPage = 20) {
  const collection = collectionFor(kind);
  return ajax(`${BASE_PATH}/${collection}.json`, {
    type: "GET",
    data: { page, per_page: perPage },
  }).then((response) => ({
    items: response[collection] || [],
    meta: response.meta || {
      page,
      per_page: perPage,
      total: 0,
      total_pages: 0,
      has_more: false,
    },
  }));
}

export function createFlagBlock(kind, targetId) {
  const collection = collectionFor(kind);
  return ajax(`${BASE_PATH}/${collection}.json`, {
    type: "POST",
    data: { target_id: targetId },
  });
}

export function removeFlagBlock(kind, targetId) {
  const collection = collectionFor(kind);
  return ajax(`${BASE_PATH}/${collection}/${targetId}.json`, {
    type: "DELETE",
  });
}
