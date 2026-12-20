# frozen_string_literal: true

# name: jaa-ai-billing
# about: Bills forum members for Discourse AI composer-helper use at Muse Wonder cost + 50%, through Just Ask Aria's existing Stripe (via the forum-ai-pay Supabase edge function).
# version: 1.0.0
# author: Just Ask Aria
# url: https://github.com/techytonys/jaa-ai-billing

enabled_site_setting :jaa_ai_billing_enabled

register_asset "stylesheets/common/jaa-ai-billing.scss"

register_svg_icon "robot"

module ::JaaAiBilling
  PLUGIN_NAME = "jaa-ai-billing"
  PAID_THROUGH_FIELD = "jaa_ai_paid_through"
end

require_relative "lib/jaa_ai_billing/engine"
require_relative "lib/jaa_ai_billing/balance"
require_relative "lib/jaa_ai_billing/assistant_controller_patch"

after_initialize do
  # The member's AI Usage page lives inside Preferences (served by core's
  # users#preferences, like discourse-rewind's preferences page).
  Discourse::Application.routes.append do
    get "u/:username/preferences/ai-usage" => "users#preferences",
        :constraints => {
          username: RouteFormat.username,
        }
  end

  Discourse::Application.routes.append { mount JaaAiBilling::Engine, at: "/jaa-ai-billing" }

  # Pause enforcement: extend discourse-ai's own helper access guard. Both
  # composer-suggestion before_actions funnel through
  # ensure_user_is_in_any_allowed_group!, so this one prepend blocks every
  # helper entry point for over-threshold members (staff exempt) and lifts
  # automatically once their paid-through marker covers the balance.
  if defined?(DiscourseAi::AiHelper::AssistantController)
    DiscourseAi::AiHelper::AssistantController.prepend(
      JaaAiBilling::AssistantControllerPatch,
    )
  end
end
