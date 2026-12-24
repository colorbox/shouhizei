require 'shouhizei/version'
require 'yaml'
# ActiveSupport 6.0 - 7.0 uses Logger without requiring it and fails to load
# with concurrent-ruby >= 1.3.5, so logger must be required first.
require 'logger'
require 'active_support'
require 'active_support/time'

module Shouhizei
  RoundUp = 'Up'.freeze
  RoundDown = 'Down'.freeze
  Round = 'Round'.freeze
  ROUNDINGS = [RoundUp, RoundDown, Round].freeze

  def self.rate_on(time = Time.current, reduced: false)
    raise ArgumentError, 'time must not be nil' if time.nil?

    date = time.in_time_zone('Asia/Tokyo').to_date
    unless [true, false].include?(reduced)
      raise ArgumentError, "reduced must be true or false: #{reduced.inspect}"
    end

    rate_list.reverse_each do |key_date, rate|
      rate_key = reduced && rate['reduced'] ? 'reduced' : 'default'

      return rate[rate_key].to_r if date >= key_date
    end
    0.0r
  end

  def self.including(price:, time: Time.current, reduced: false, rounding: config[:rounding])
    unless ROUNDINGS.include?(rounding)
      raise ArgumentError,
            "invalid rounding: #{rounding.inspect} " \
            "(must be one of Shouhizei::RoundUp, Shouhizei::RoundDown, Shouhizei::Round)"
    end

    including_price = price + price * rate_on(time, reduced: reduced)

    return including_price.round if rounding == Round
    return including_price.ceil if rounding == RoundUp
    including_price.floor
  end

  def self.config
    @@config ||= {rounding: RoundDown}
  end

  def self.rate_list
    @@rate_list ||= begin
      path = File.expand_path('./../rate_list.yml', __FILE__)
      list = YAML.safe_load_file(path, permitted_classes: [Date])
      list.each_value { |rate| rate.each_value(&:freeze).freeze }
      list.freeze
    end
  end
  private_class_method :rate_list
end
