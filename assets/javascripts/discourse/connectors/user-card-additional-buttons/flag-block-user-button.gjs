import FlagBlockUserButton from "../../components/flag-block-user-button";

export default <template>
  <FlagBlockUserButton
    @user={{@outletArgs.user}}
    @close={{@outletArgs.close}}
  />
</template>;
