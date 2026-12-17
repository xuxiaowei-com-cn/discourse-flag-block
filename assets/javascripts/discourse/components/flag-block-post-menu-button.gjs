import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import FlagBlockModal from "./flag-block-modal";

export default class FlagBlockPostMenuButton extends Component {
  @service currentUser;
  @service modal;
  @service siteSettings;

  static shouldRender(args, helper) {
    const user = args.state?.currentUser || helper.currentUser;
    const post = args.post;

    return Boolean(
      helper.siteSettings.flag_block_enabled &&
        user &&
        !user.staff &&
        post &&
        post.user_id !== user.id &&
        post.archetype !== "private_message"
    );
  }

  static hidden() {
    return true;
  }

  @action
  openModal() {
    this.modal.show(FlagBlockModal, {
      model: {
        post: this.args.post,
        currentUser: this.currentUser,
      },
    });
  }

  <template>
    <DButton
      class="post-action-menu__flag-block"
      @action={{this.openModal}}
      @icon="ban"
      @title="flag_block.post_menu.title"
      @ariaLabel="flag_block.post_menu.title"
      @translatedLabel={{if @showLabel (i18n "flag_block.post_menu.title")}}
    />
  </template>
}
