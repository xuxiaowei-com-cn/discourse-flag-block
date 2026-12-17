import Component from "@glimmer/component";
import { service } from "@ember/service";
import DNavigationItem from "discourse/ui-kit/d-navigation-item";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default class FlagBlockActivityTab extends Component {
  @service currentUser;
  @service siteSettings;

  get showTab() {
    const user = this.args.outletArgs?.model;

    return Boolean(
      this.siteSettings.flag_block_enabled &&
        this.currentUser &&
        !this.currentUser.staff &&
        user &&
        user.id === this.currentUser.id
    );
  }

  <template>
    {{#if this.showTab}}
      <DNavigationItem
        class="user-nav__activity-flag-block"
        @ariaCurrentContext="subNav"
        @route="userActivity.blocked"
      >
        {{dIcon "ban"}}
        <span>{{i18n "flag_block.nav.title"}}</span>
      </DNavigationItem>
    {{/if}}
  </template>
}
