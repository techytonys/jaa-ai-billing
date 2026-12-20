import { on } from "@ember/modifier";
import bodyClass from "discourse/helpers/body-class";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default <template>
  {{bodyClass "user-preferences-ai-usage-page"}}

  <div class="jaa-ai-billing">
    <p class="jaa-ai-billing-intro">{{i18n "jaa_ai_billing.intro"}}</p>

    {{#if @controller.paidFlash}}
      <div class="alert alert-success jaa-ai-billing-paid">
        <strong>{{i18n "jaa_ai_billing.paid_title"}}</strong>
        <p>{{i18n "jaa_ai_billing.paid_body"}}</p>
      </div>
    {{/if}}

    {{#if @controller.verifyFailed}}
      <div class="alert alert-error jaa-ai-billing-verify-failed">
        <p>{{i18n "jaa_ai_billing.verify_failed"}}</p>
      </div>
    {{/if}}

    {{#if @controller.isPaused}}
      <div class="alert alert-error jaa-ai-billing-paused">
        <p>{{i18n "jaa_ai_billing.paused_notice"}}</p>
      </div>
    {{/if}}

    <div class="jaa-ai-billing-card">
      <div class="jaa-ai-billing-due-row">
        <span class="jaa-ai-billing-due-label">{{i18n
            "jaa_ai_billing.due_label"
          }}</span>
        <span class="jaa-ai-billing-due-amount">{{@controller.dueFormatted}}</span>
      </div>

      {{#if @controller.balance}}
        <div class="jaa-ai-billing-meta">
          <span>{{i18n "jaa_ai_billing.uses_label"}}:
            {{@controller.balance.calls}}</span>
          <span>{{i18n "jaa_ai_billing.tokens_label"}}:
            {{@controller.balance.total_tokens}}</span>
        </div>
      {{/if}}

      {{#if @controller.dueCents}}
        {{#if @controller.showBelowMinimum}}
          <p class="jaa-ai-billing-note">{{i18n
              "jaa_ai_billing.below_minimum"
            }}</p>
        {{/if}}
        <button
          type="button"
          class="btn btn-primary jaa-ai-billing-pay"
          disabled={{unless @controller.canPay true}}
          {{on "click" @controller.pay}}
        >
          {{dIcon "credit-card"}}
          {{#if @controller.paying}}
            {{i18n "jaa_ai_billing.paying"}}
          {{else}}
            {{i18n "jaa_ai_billing.pay_button"}}
          {{/if}}
        </button>
      {{else}}
        <p class="jaa-ai-billing-note">{{i18n "jaa_ai_billing.no_balance"}}</p>
      {{/if}}
    </div>
  </div>
</template>
