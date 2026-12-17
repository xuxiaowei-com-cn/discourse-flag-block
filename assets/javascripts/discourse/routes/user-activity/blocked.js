import { service } from "@ember/service";
import DiscourseRoute from "discourse/routes/discourse";

export default class UserActivityBlocked extends DiscourseRoute {
  @service currentUser;
  @service router;
  @service siteSettings;

  model() {
    const user = this.modelFor("user");

    if (
      !this.siteSettings.flag_block_enabled ||
      !this.currentUser ||
      this.currentUser.staff ||
      !user ||
      user.id !== this.currentUser.id
    ) {
      this.router.replaceWith("userActivity");
      return;
    }

    return user;
  }
}
