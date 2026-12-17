import { withPluginApi } from "discourse/lib/plugin-api";
import FlagBlockPostMenuButton from "../components/flag-block-post-menu-button";

export default {
  name: "flag-block",

  initialize(container) {
    const siteSettings = container.lookup("service:site-settings");
    if (!siteSettings.flag_block_enabled) {
      return;
    }

    withPluginApi((api) => {
      api.registerValueTransformer(
        "post-menu-buttons",
        ({ value: dag }) => {
          dag.add("flagBlock", FlagBlockPostMenuButton);
        }
      );

      api.addUserNavSidebarLink("activity", {
        name: "activity-flag-blocked",
        route: "userActivity.blocked",
        label: "flag_block.nav.title",
        icon: "ban",
        displayed: ({ siteSettings, currentUser, user }) =>
          siteSettings.flag_block_enabled &&
          currentUser &&
          !currentUser.staff &&
          user &&
          user.id === currentUser.id,
      });
    });
  },
};
