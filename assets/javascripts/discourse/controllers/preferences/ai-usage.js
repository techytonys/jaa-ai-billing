import Controller from "@ember/controller";
import { action } from "@ember/object";
import { tracked } from "@glimmer/tracking";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";

export default class PreferencesAiUsageController extends Controller {
  queryParams = ["session_id"];

  @tracked session_id = null;
  @tracked paying = false;
  @tracked verifying = false;
  @tracked paidFlash = false;
  @tracked verifyFailed = false;

  subpageTitle = i18n("jaa_ai_billing.title");

  get balance() {
    return this.model?.balance;
  }

  get dueCents() {
    return this.balance?.due_cents ?? 0;
  }

  get dueFormatted() {
    return `$${((this.balance?.due_usd ?? 0)).toFixed(2)}`;
  }

  get canPay() {
    return this.dueCents >= 50 && !this.paying;
  }

  get showBelowMinimum() {
    return this.balance?.below_minimum;
  }

  get isPaused() {
    return this.balance?.paused;
  }

  @action
  async pay() {
    this.paying = true;
    try {
      const result = await ajax("/jaa-ai-billing/checkout", { type: "POST" });
      if (result.status === "ok" && result.checkout_url) {
        window.location.assign(result.checkout_url);
        return;
      }
      // below_minimum / no_balance: refresh the numbers and stay put.
      await this.refreshBalance();
    } catch (e) {
      popupAjaxError(e);
    } finally {
      this.paying = false;
    }
  }

  @action
  async verifyPayment() {
    const sessionId =
      this.session_id ||
      new URLSearchParams(window.location.search).get("session_id");
    if (!sessionId || this.verifying) {
      return;
    }
    this.verifying = true;
    this.verifyFailed = false;
    try {
      const result = await ajax("/jaa-ai-billing/verify", {
        type: "POST",
        data: { session_id: sessionId },
      });
      if (result.status === "paid") {
        this.paidFlash = true;
        if (result.balance) {
          this.model = { ...this.model, balance: result.balance };
        } else {
          await this.refreshBalance();
        }
      } else {
        this.verifyFailed = true;
      }
    } catch {
      this.verifyFailed = true;
    } finally {
      this.verifying = false;
      this.session_id = null;
    }
  }

  async refreshBalance() {
    try {
      const balance = await ajax("/jaa-ai-billing/balance");
      this.model = { ...this.model, balance };
    } catch {
      // Keep the last known numbers on screen.
    }
  }
}
