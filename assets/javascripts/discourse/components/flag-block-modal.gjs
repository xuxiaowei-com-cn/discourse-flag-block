import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";
import { createFlagBlock } from "../lib/flag-block-api";

export default class FlagBlockModal extends Component {
  @service siteSettings;

  @tracked selected = "post";
  @tracked loading = false;

  constructor() {
    super(...arguments);
    this.selected = this.options[0]?.value || "topic";
  }

  get post() {
    return this.args.model.post;
  }

  get isFirstPost() {
    return this.post.post_number === 1;
  }

  get options() {
    const options = [];

    if (this.isFirstPost) {
      options.push({
        value: "topic",
        kind: "topic",
        id: this.post.topic_id,
        label: i18n("flag_block.modal.options.topic.label"),
        description: i18n("flag_block.modal.options.first_post.description"),
      });
    } else {
      options.push({
        value: "post",
        kind: "post",
        id: this.post.id,
        label: i18n("flag_block.modal.options.post.label"),
        description: i18n("flag_block.modal.options.post.description"),
      });
      options.push({
        value: "topic",
        kind: "topic",
        id: this.post.topic_id,
        label: i18n("flag_block.modal.options.topic.label"),
        description: i18n("flag_block.modal.options.topic.description"),
      });
    }

    if (this.post.user_id !== this.currentUserId) {
      options.push({
        value: "user",
        kind: "user",
        id: this.post.user_id,
        label: i18n("flag_block.modal.options.user.label", {
          username: this.post.username,
        }),
        description: i18n("flag_block.modal.options.user.description"),
      });
    }

    return options;
  }

  get currentUserId() {
    return this.args.model.currentUser?.id;
  }

  get cascadeHint() {
    if (!this.siteSettings.flag_block_block_user_when_blocking_content) {
      return null;
    }

    return i18n("flag_block.modal.cascade_hint");
  }

  @action
  selectOption(value) {
    this.selected = value;
  }

  @action
  async submit() {
    if (this.loading) {
      return;
    }

    const option = this.options.find((item) => item.value === this.selected);
    if (!option) {
      return;
    }

    this.loading = true;
    try {
      await createFlagBlock(option.kind, option.id);
      this.args.closeModal();

      if (this.removesCurrentTopic(option)) {
        window.location.href = "/";
      } else {
        window.location.reload();
      }
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.loading = false;
    }
  }

  removesCurrentTopic(option) {
    if (option.kind === "topic") {
      return true;
    }

    if (option.kind === "user") {
      return this.post.user_id === this.post.topicCreatedById;
    }

    return (
      this.siteSettings.flag_block_block_user_when_blocking_content &&
      this.post.user_id === this.post.topicCreatedById
    );
  }

  <template>
    <DModal
      class="flag-block-modal"
      @closeModal={{@closeModal}}
      @title={{i18n "flag_block.modal.title"}}
    >
      <:body>
        <p class="flag-block-modal__intro">
          {{i18n "flag_block.modal.intro"}}
        </p>

        {{#if this.cascadeHint}}
          <div class="flag-block-modal__hint">
            {{this.cascadeHint}}
          </div>
        {{/if}}

        <div class="flag-block-modal__options" role="radiogroup">
          {{#each this.options as |option|}}
            <button
              type="button"
              class="flag-block-modal__option {{if
                (eq this.selected option.value)
                'is-selected'
              }}"
              role="radio"
              aria-checked={{eq this.selected option.value}}
              {{on "click" (fn this.selectOption option.value)}}
            >
              <span class="flag-block-modal__radio" aria-hidden="true"></span>
              <span>
                <span class="flag-block-modal__option-label">{{option.label}}</span>
                <span class="flag-block-modal__option-description">
                  {{option.description}}
                </span>
              </span>
            </button>
          {{/each}}
        </div>
      </:body>

      <:footer>
        <DButton
          @action={{@closeModal}}
          @label="flag_block.modal.cancel"
          @disabled={{this.loading}}
        />
        <DButton
          class="btn-primary flag-block-modal__confirm"
          @action={{this.submit}}
          @label="flag_block.modal.confirm"
          @disabled={{this.loading}}
          @isLoading={{this.loading}}
        />
      </:footer>
    </DModal>
  </template>
}
