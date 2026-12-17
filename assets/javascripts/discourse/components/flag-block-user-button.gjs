import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import { createFlagBlock, removeFlagBlock } from "../lib/flag-block-api";

export default class FlagBlockUserButton extends Component {
  @service currentUser;
  @service siteSettings;

  @tracked blocked =
    this.args.user?.flag_block_blocked_by_current_user ?? false;
  @tracked loading = false;

  get canBlock() {
    const user = this.args.user;

    return Boolean(
      this.siteSettings.flag_block_enabled &&
        user &&
        this.currentUser &&
        !this.currentUser.staff &&
        user.id !== this.currentUser.id
    );
  }

  get label() {
    return this.blocked
      ? "flag_block.user_actions.unblock"
      : "flag_block.user_actions.block";
  }

  @action
  async toggleBlock() {
    if (this.loading) {
      return;
    }

    this.loading = true;
    try {
      if (this.blocked) {
        await removeFlagBlock("user", this.args.user.id);
        this.args.close?.();
        window.location.reload();
      } else {
        await createFlagBlock("user", this.args.user.id);
        this.args.close?.();
        // The current page may be this user's topic, which becomes a 404 after
        // blocking. Leave for the topic list instead of reloading into an error.
        window.location.href = "/";
      }
    } catch (error) {
      popupAjaxError(error);
      this.loading = false;
    }
  }

  <template>
    {{#if this.canBlock}}
      <li class="flag-block-user-control">
        <DButton
          class={{if
            this.blocked
            "flag-block-user-button is-blocked"
            "flag-block-user-button"
          }}
          @action={{this.toggleBlock}}
          @icon={{if this.blocked "user-check" "ban"}}
          @label={{this.label}}
          @title={{this.label}}
          @disabled={{this.loading}}
          @isLoading={{this.loading}}
        />
      </li>
    {{/if}}
  </template>
}
