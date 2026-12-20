# frozen_string_literal: true

module JaaAiBilling
  # Pause enforcement for the Discourse AI composer helper.
  #
  # discourse-ai's AssistantController guards every helper action through
  # two before_actions (ensure_can_request_composer_suggestions and
  # ensure_can_request_stream_suggestions), and BOTH funnel into the
  # single private method ensure_user_is_in_any_allowed_group!. This
  # prepend extends that one choke point: after the group check passes,
  # a non-staff member whose unpaid AI balance exceeds the pause
  # threshold (SiteSetting.jaa_ai_pause_threshold_usd, $5.00 default)
  # gets a 403 with the reason, which halts the before_action chain.
  # Paying sets the member's paid-through marker, the balance drops to
  # zero, and the same check passes again — no other state to unwind.
  module AssistantControllerPatch
    def ensure_user_is_in_any_allowed_group!(allowed_groups)
      super

      return if !SiteSetting.jaa_ai_billing_enabled
      return if current_user.nil? || current_user.staff?

      if JaaAiBilling::Balance.paused?(current_user)
        render_json_error(
          I18n.t(
            "jaa_ai_billing.errors.paused",
            threshold: format("$%.2f", SiteSetting.jaa_ai_pause_threshold_usd.to_s.to_f),
          ),
          status: 403,
        )
      end
    end
  end
end
