# frozen_string_literal: true

require "net/http"
require "uri"
require "json"

module JaaAiBilling
  # JSON API behind the member's AI Usage preferences page.
  #
  # The amount is ALWAYS computed here, server-side, from discourse-ai's
  # audit logs (JaaAiBilling::Balance) — the browser never names a price.
  # Checkout/verify are delegated to the forum-ai-pay Supabase edge
  # function (Tony's existing Stripe + receipt plumbing) over the shared
  # secret in SiteSetting.jaa_ai_billing_secret.
  class BillingController < ::ApplicationController
    requires_plugin PLUGIN_NAME
    requires_login

    def show
      render json: JaaAiBilling::Balance.public_summary(current_user)
    end

    def checkout
      summary = JaaAiBilling::Balance.summary(current_user)
      if summary[:calls].zero? || summary[:due_cents] <= 0
        return render json: { status: "no_balance", due_usd: summary[:due_usd] }
      end
      if summary[:due_cents] < JaaAiBilling::Balance::STRIPE_MINIMUM_CENTS
        return(
          render json: {
                   status: "below_minimum",
                   due_usd: summary[:due_usd],
                   minimum_usd: JaaAiBilling::Balance::STRIPE_MINIMUM_CENTS / 100.0,
                 }
        )
      end

      result =
        call_edge_function(
          "create_checkout",
          email: current_user.email,
          username: current_user.username,
          discourse_user_id: current_user.id,
          amount_cents: summary[:due_cents],
          calls: summary[:calls],
          tokens: summary[:total_tokens],
          covers_through: summary[:covers_through]&.utc&.iso8601,
          success_url:
            "#{Discourse.base_url}/u/#{current_user.username_lower}/preferences/ai-usage?session_id={CHECKOUT_SESSION_ID}",
          cancel_url:
            "#{Discourse.base_url}/u/#{current_user.username_lower}/preferences/ai-usage",
        )
      render json: result.body, status: result.status
    end

    def verify
      session_id = params[:session_id].to_s
      return render_json_error("session_id required", status: 400) if session_id.blank?

      result =
        call_edge_function(
          "verify_payment",
          session_id: session_id,
          email: current_user.email,
        )
      body = result.body
      if result.status == 200 && body["status"] == "paid" && body["paid_through"].present?
        begin
          JaaAiBilling::Balance.set_paid_through!(
            current_user,
            Time.zone.parse(body["paid_through"].to_s),
          )
        rescue ArgumentError
          # A paid charge with an unparseable marker still counts as paid;
          # the balance simply re-derives from the audit logs.
        end
      end
      render json: body.merge("balance" => JaaAiBilling::Balance.public_summary(current_user)),
             status: result.status
    end

    private

    EdgeResult = Struct.new(:status, :body)

    def call_edge_function(action, payload)
      endpoint = SiteSetting.jaa_ai_billing_endpoint.to_s
      secret = SiteSetting.jaa_ai_billing_secret.to_s
      raise "jaa_ai_billing_endpoint not configured" if endpoint.blank?
      raise "jaa_ai_billing_secret not configured" if secret.blank?

      uri = URI.parse(endpoint)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = 10
      http.read_timeout = 30
      request = Net::HTTP::Post.new(uri.request_uri)
      request["Content-Type"] = "application/json"
      request["x-forum-secret"] = secret
      request.body = payload.merge(action: action).to_json
      response = http.request(request)
      body =
        begin
          JSON.parse(response.body.to_s)
        rescue JSON::ParserError
          { "error" => "bad_edge_response" }
        end
      EdgeResult.new(response.code.to_i, body.is_a?(Hash) ? body : { "error" => "bad_edge_response" })
    rescue => e
      EdgeResult.new(502, { "error" => "edge_unreachable", "detail" => e.message })
    end
  end
end
