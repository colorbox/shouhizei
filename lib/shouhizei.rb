require 'shouhizei/version'
require 'yaml'
require 'active_support'
require 'active_support/time'

module Shouhizei
  RoundUp = 'Up'
  RoundDown = 'Down'
  Round = 'Round'
  ROUNDINGS = [RoundUp, RoundDown, Round].freeze

  def self.rate_on(time = Time.current, reduced: false)
    validate_time!(time)

    date = time.in_time_zone('Asia/Tokyo').to_date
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

  def self.validate_time!(time)
    raise ArgumentError, 'time must not be nil' if time.nil?
    raise ArgumentError, "invalid time: #{time.inspect}" unless time.respond_to?(:in_time_zone)
    return unless time.is_a?(String)

    year, month, day = Date._parse(time).values_at(:year, :mon, :mday)
    return if year && month && day && Date.valid_date?(year, month, day)

    raise ArgumentError, "invalid time: #{time.inspect}"
  end
  private_class_method :validate_time!
end
