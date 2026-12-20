import Route from "@ember/routing/route";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";

export default class PreferencesAiUsageRoute extends Route {
  @service router;

  templateName = "preferences/ai-usage";

  async model() {
    const user = this.modelFor("user");
    let balance = null;
    try {
      balance = await ajax("/jaa-ai-billing/balance");
    } catch {
      balance = null;
    }
    return { user, balance };
  }

  setupController(controller, model) {
    if (this.currentUser.id !== model.user.id) {
      this.router.replaceWith("userActivity");
      return;
    }
    super.setupController(controller, model);
    if (controller.session_id) {
      controller.verifyPayment();
    }
  }
}
