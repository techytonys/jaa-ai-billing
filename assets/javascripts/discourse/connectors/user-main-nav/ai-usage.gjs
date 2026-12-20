import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default class AiUsageMainNav extends Component {
  @service currentUser;

  get viewingSelf() {
    return (
      this.currentUser &&
      this.currentUser.username.toLowerCase() ===
        this.args.model.username.toLowerCase()
    );
  }

  <template>
    <li
      class={{dConcatClass
        "user-main-nav-outlet"
        "ai-usage"
        (unless this.viewingSelf "hidden")
      }}
      ...attributes
    >
      <LinkTo @route="preferences.ai-usage">
        {{dIcon "robot"}}
        <span>{{i18n "jaa_ai_billing.navigation"}}</span>
      </LinkTo>
    </li>
  </template>
}
