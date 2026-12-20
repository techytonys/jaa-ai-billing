# frozen_string_literal: true

module JaaAiBilling
  # Balance math for forum AI helper billing.
  #
  # Rates: the SAME Muse Wonder rates Tony's backend uses for Thread
  # Lytics AI billing. The raw (at-cost) rates are Meta's published
  # Standard rates for muse-wonder-1.0 — input $4.00 / 1M tokens, cached
  # input $0.20 / 1M, output $20.00 / 1M — recorded in Tony's migration
  # 075_aria_usage.sql and used by wc-api to store raw_cost_usd; the
  # billed price is raw x 1.5 (Tony's standing 50% markup), computed at
  # read time there and here. (The report-aria-api-call edge function
  # folds the same markup into its stored rates: $6.00 / $30.00 per 1M.)
  #
  # Usage source: discourse-ai's own AiApiAuditLog rows for the composer
  # helper (feature_name "ai_helper", successful responses only — failed
  # calls are never billed), minus everything at or before the member's
  # paid-through marker (a user custom field set from the edge function's
  # verified-payment response).
  class Balance
    INPUT_RATE_PER_MILLION = 4.00
    CACHED_INPUT_RATE_PER_MILLION = 0.20
    OUTPUT_RATE_PER_MILLION = 20.00
    MARKUP = 1.5
    HELPER_FEATURE = "ai_helper"
    STRIPE_MINIMUM_CENTS = 50

    def self.paid_through(user)
      raw = user.custom_fields[JaaAiBilling::PAID_THROUGH_FIELD]
      return nil if raw.blank?

      begin
        Time.zone.parse(raw.to_s)
      rescue ArgumentError
        nil
      end
    end

    def self.set_paid_through!(user, time)
      user.custom_fields[JaaAiBilling::PAID_THROUGH_FIELD] = time.utc.iso8601
      user.save_custom_fields(true)
    end

    def self.usage_rows(user)
      scope =
        AiApiAuditLog.successful_requests.where(
          user_id: user.id,
          feature_name: HELPER_FEATURE,
        )
      pt = paid_through(user)
      scope = scope.where("created_at > ?", pt) if pt
      scope.order(:created_at)
    end

    def self.raw_cost_usd(input_tokens:, cached_tokens:, output_tokens:)
      non_cached = [input_tokens - cached_tokens, 0].max
      (non_cached * INPUT_RATE_PER_MILLION / 1_000_000.0) +
        (cached_tokens * CACHED_INPUT_RATE_PER_MILLION / 1_000_000.0) +
        (output_tokens * OUTPUT_RATE_PER_MILLION / 1_000_000.0)
    end

    def self.summary(user)
      rows = usage_rows(user).to_a
      input = rows.sum { |r| r.request_tokens.to_i }
      cached = rows.sum { |r| r.cache_read_tokens.to_i }
      output = rows.sum { |r| r.response_tokens.to_i }
      raw = raw_cost_usd(input_tokens: input, cached_tokens: cached, output_tokens: output)
      due_usd = (raw * MARKUP).round(2)
      {
        calls: rows.size,
        input_tokens: input,
        cached_tokens: cached,
        output_tokens: output,
        total_tokens: input + output,
        raw_cost_usd: raw.round(6),
        due_usd: due_usd,
        due_cents: (due_usd * 100).round,
        covers_through: rows.last&.created_at,
        paid_through: paid_through(user),
      }
    end

    def self.threshold_cents
      (SiteSetting.jaa_ai_pause_threshold_usd.to_s.to_f * 100).round
    end

    # The pause rule (Tony's order): AI help pauses once the unpaid
    # balance EXCEEDS the threshold ($5.00 by default — one site setting).
    def self.paused?(user)
      return false if user.nil?

      summary(user)[:due_cents] > threshold_cents
    end

    def self.public_summary(user)
      s = summary(user)
      {
        calls: s[:calls],
        total_tokens: s[:total_tokens],
        due_usd: s[:due_usd],
        due_cents: s[:due_cents],
        below_minimum: s[:due_cents] > 0 && s[:due_cents] < STRIPE_MINIMUM_CENTS,
        minimum_usd: STRIPE_MINIMUM_CENTS / 100.0,
        paused: paused?(user),
        threshold_usd: SiteSetting.jaa_ai_pause_threshold_usd.to_s.to_f,
        paid_through: s[:paid_through]&.utc&.iso8601,
      }
    end
  end
end
