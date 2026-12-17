import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";
import {
  fetchFlagBlocked,
  removeFlagBlock,
} from "../lib/flag-block-api";

export default class FlagBlockManager extends Component {
  @tracked activeTab = "user";
  @tracked items = [];
  @tracked meta = null;
  @tracked loading = true;
  @tracked busyId = null;

  constructor() {
    super(...arguments);
    this.load("user", 1);
  }

  get tabs() {
    return [
      { key: "user", label: i18n("flag_block.tabs.users") },
      { key: "topic", label: i18n("flag_block.tabs.topics") },
      { key: "post", label: i18n("flag_block.tabs.posts") },
    ];
  }

  get hasPreviousPage() {
    return (this.meta?.page || 1) > 1;
  }

  get hasNextPage() {
    return Boolean(this.meta?.has_more);
  }

  idFor(item, kind) {
    if (kind === "user") {
      return item.user_id;
    }
    if (kind === "topic") {
      return item.topic_id;
    }
    return item.post_id;
  }

  formatDate(value) {
    return new Date(value).toLocaleString();
  }

  @action
  async selectTab(kind) {
    if (this.activeTab === kind || this.loading) {
      return;
    }

    this.activeTab = kind;
    this.items = [];
    this.meta = null;
    await this.load(kind, 1);
  }

  @action
  async load(kind, page) {
    this.loading = true;
    try {
      const result = await fetchFlagBlocked(kind, page);
      if (this.activeTab !== kind) {
        return;
      }

      this.items = result.items.map((item) => ({
        ...item,
        id: this.idFor(item, kind),
      }));
      this.meta = result.meta;
    } catch (error) {
      popupAjaxError(error);
    } finally {
      if (this.activeTab === kind) {
        this.loading = false;
      }
    }
  }

  @action
  async remove(item) {
    const kind = this.activeTab;
    this.busyId = item.id;

    try {
      await removeFlagBlock(kind, item.id);
      const page = this.meta?.page || 1;
      const nextPage = this.items.length === 1 && page > 1 ? page - 1 : page;
      await this.load(kind, nextPage);
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.busyId = null;
    }
  }

  @action
  previousPage() {
    if (this.hasPreviousPage && !this.loading) {
      this.load(this.activeTab, this.meta.page - 1);
    }
  }

  @action
  nextPage() {
    if (this.hasNextPage && !this.loading) {
      this.load(this.activeTab, this.meta.page + 1);
    }
  }

  <template>
    <div class="flag-block-manager">
      <div class="flag-block-manager__header">
        <div>
          <h2>{{i18n "flag_block.manager.title"}}</h2>
          <p>{{i18n "flag_block.manager.description"}}</p>
        </div>
      </div>

      <nav
        class="flag-block-manager__tabs"
        aria-label={{i18n "flag_block.manager.tabs_aria"}}
      >
        {{#each this.tabs as |tab|}}
          <button
            type="button"
            class="flag-block-manager__tab {{if
              (eq this.activeTab tab.key)
              'is-active'
            }}"
            aria-pressed={{eq this.activeTab tab.key}}
            {{on "click" (fn this.selectTab tab.key)}}
          >
            {{tab.label}}
          </button>
        {{/each}}
      </nav>

      {{#if this.loading}}
        <div class="flag-block-manager__loading">
          {{i18n "flag_block.manager.loading"}}
        </div>
      {{else if this.items.length}}
        <ul class="flag-block-manager__list">
          {{#each this.items as |item|}}
            <li class="flag-block-manager__row">
              <div class="flag-block-manager__content">
                {{#if (eq this.activeTab "user")}}
                  <a
                    class="flag-block-manager__title"
                    href={{item.profile_url}}
                  >@{{item.username}}</a>
                  {{#if item.name}}
                    <span class="flag-block-manager__secondary">
                      {{item.name}}
                    </span>
                  {{/if}}
                {{else if (eq this.activeTab "topic")}}
                  <span class="flag-block-manager__title">
                    {{item.title}}
                  </span>
                  <span class="flag-block-manager__secondary">
                    @{{item.author_username}}
                  </span>
                {{else}}
                  <span class="flag-block-manager__title">
                    {{item.topic_title}}
                  </span>
                  <span class="flag-block-manager__secondary">
                    #{{item.post_number}} · @{{item.author_username}}
                  </span>
                  <span class="flag-block-manager__excerpt">
                    {{item.excerpt}}
                  </span>
                {{/if}}
                <span class="flag-block-manager__date">
                  {{i18n "flag_block.manager.blocked_at"}}
                  {{this.formatDate item.blocked_at}}
                </span>
              </div>

              <button
                type="button"
                class="btn btn-default flag-block-manager__remove"
                disabled={{eq this.busyId item.id}}
                {{on "click" (fn this.remove item)}}
              >
                {{i18n "flag_block.manager.remove"}}
              </button>
            </li>
          {{/each}}
        </ul>

        <div class="flag-block-manager__pagination">
          <span class="flag-block-manager__total">
            {{i18n "flag_block.manager.total" count=this.meta.total}}
          </span>
          <span class="flag-block-manager__page">
            {{i18n
              "flag_block.manager.page"
              page=this.meta.page
              total_pages=this.meta.total_pages
            }}
          </span>
          <button
            type="button"
            class="btn btn-default"
            disabled={{not this.hasPreviousPage}}
            {{on "click" this.previousPage}}
          >
            {{i18n "flag_block.manager.previous"}}
          </button>
          <button
            type="button"
            class="btn btn-default"
            disabled={{not this.hasNextPage}}
            {{on "click" this.nextPage}}
          >
            {{i18n "flag_block.manager.next"}}
          </button>
        </div>
      {{else}}
        <div class="flag-block-manager__empty">
          {{i18n "flag_block.manager.empty"}}
        </div>
      {{/if}}
    </div>
  </template>
}
