import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default class AiUsagePreferencesNav extends Component {
  @service currentUser;

  get viewingSelf() {
    return (
      this.currentUser &&
      this.args.model &&
      this.currentUser.username.toLowerCase() ===
        this.args.model.username.toLowerCase()
    );
  }

  <template>
    {{#if this.viewingSelf}}
      <li class="user-nav__preferences-ai-usage">
        <LinkTo @route="preferences.ai-usage">
          {{dIcon "robot"}}
          <span>{{i18n "jaa_ai_billing.navigation"}}</span>
        </LinkTo>
      </li>
    {{/if}}
  </template>
}
