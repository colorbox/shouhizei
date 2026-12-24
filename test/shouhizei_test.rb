require 'test_helper'
require 'timecop'

class ShouhizeiTest < Minitest::Test
  def setup
    @original_zone = Time.zone
    @original_rounding = Shouhizei.config[:rounding]
  end

  def teardown
    Time.zone = @original_zone
    Shouhizei.config[:rounding] = @original_rounding
  end

  def test_rate_on_accepts_various_time_types
    assert_equal(0.08r, Shouhizei.rate_on(Date.new(2019, 9, 30)))
    assert_equal(0.1r, Shouhizei.rate_on(Date.new(2019, 10, 1)))
    assert_equal(0.1r, Shouhizei.rate_on('2019-10-01'))
    assert_equal(0.1r, Shouhizei.rate_on(DateTime.new(2019, 9, 30, 15, 0, 0)))
    assert_equal(0.08r, Shouhizei.rate_on(Time.utc(2019, 9, 30, 14, 59, 59)))
    assert_equal(0.1r, Shouhizei.rate_on(Time.utc(2019, 9, 30, 15, 0, 0)))
  end

  def test_rate_on
    Time.zone = 'Asia/Tokyo'
    assert_equal(0.0r,  Shouhizei.rate_on(Time.zone.local(1989, 3, 31)))
    assert_equal(0.03r, Shouhizei.rate_on(Time.zone.local(1989, 4, 1)))
    assert_equal(0.03r, Shouhizei.rate_on(Time.zone.local(1997, 3, 31)))
    assert_equal(0.05r, Shouhizei.rate_on(Time.zone.local(1997, 4, 1)))
    assert_equal(0.05r, Shouhizei.rate_on(Time.zone.local(2014, 3, 31)))
    assert_equal(0.08r, Shouhizei.rate_on(Time.zone.local(2014, 4, 1)))
    assert_equal(0.08r, Shouhizei.rate_on(Time.zone.local(2019, 9, 30)))
    assert_equal(0.08r, Shouhizei.rate_on(Time.zone.local(2019, 9, 30), reduced: true))
    assert_equal(0.1r, Shouhizei.rate_on(Time.zone.local(2019, 10, 01)))
    assert_equal(0.1r, Shouhizei.rate_on(Time.zone.local(2019, 12, 01)))
    assert_equal(0.08r, Shouhizei.rate_on(Time.zone.local(2019, 12, 01), reduced: true))

    Time.zone = 'Hawaii'
    assert_equal(0.03r, Shouhizei.rate_on(Time.zone.local(1989, 3, 31, 10, 0, 0)))
  end

  def test_reduced_must_be_boolean
    time = Date.new(2019, 10, 1)
    assert_equal(0.1r, Shouhizei.rate_on(time, reduced: false))
    assert_equal(0.08r, Shouhizei.rate_on(time, reduced: true))
    assert_equal(110, Shouhizei.including(price: 100, time: time, reduced: false))
    assert_equal(108, Shouhizei.including(price: 100, time: time, reduced: true))

    ['false', 'true', '', 0, 1, nil, :reduced].each do |reduced|
      error = assert_raises(ArgumentError, reduced.inspect) { Shouhizei.rate_on(time, reduced: reduced) }
      assert_includes(error.message, reduced.inspect)
      assert_raises(ArgumentError, reduced.inspect) { Shouhizei.including(price: 100, time: time, reduced: reduced) }
    end
  end

  def test_rate_list_is_private_and_frozen
    assert_raises(NoMethodError) { Shouhizei.rate_list }

    rate_list = Shouhizei.send(:rate_list)
    assert_predicate(rate_list, :frozen?)
    rate_list.each_value do |rate|
      assert_predicate(rate, :frozen?)
      rate.each_value { |value| assert_predicate(value, :frozen?) }
    end

    assert_raises(FrozenError) { rate_list[Date.new(2019, 10, 1)]['default'] = '0.5' }
    assert_raises(FrozenError) { rate_list[Date.new(2030, 1, 1)] = { 'default' => '0.5' } }
    assert_equal(0.1r, Shouhizei.rate_on(Time.utc(2020, 1, 1)))
  end

  def test_default_rounding_is_round_down
    assert_equal(Shouhizei::RoundDown, Shouhizei.config[:rounding])
    assert_equal(16, Shouhizei.including(price: 15, time: Date.new(2019, 10, 1)))
    assert_equal(16, Shouhizei.including(price: 15, time: Date.new(2019, 10, 1), reduced: true))
  end

  def test_price_calculation
    Time.zone = 'Asia/Tokyo'
    assert_equal(108, Shouhizei.including(price: 100, time: Time.zone.local(2014, 4, 1)))

    assert_equal(108, Shouhizei.including(price: 100, time: Time.zone.local(2019, 9, 30)))
    assert_equal(108, Shouhizei.including(price: 100, time: Time.zone.local(2019, 9, 30), reduced: true))
    assert_equal(110, Shouhizei.including(price: 100, time: Time.zone.local(2019, 10, 01)))
    assert_equal(108, Shouhizei.including(price: 100, time: Time.zone.local(2019, 10, 01), reduced: true))

    Timecop.freeze(Time.zone.local(2014, 4, 1)) do
      Shouhizei.config[:rounding] = Shouhizei::RoundUp
      round_up_price = Shouhizei.including(price: 10)
      assert_equal(11, round_up_price)
      assert_kind_of(Integer, round_up_price)

      Shouhizei.config[:rounding] = Shouhizei::RoundDown
      round_down_price = Shouhizei.including(price: 10)
      assert_equal(10, round_down_price)
      assert_kind_of(Integer, round_down_price)

      Shouhizei.config[:rounding] = Shouhizei::Round
      round_price = Shouhizei.including(price: 10)
      assert_equal(11, round_price)
      assert_kind_of(Integer, round_price)

      round_price = Shouhizei.including(price: 15)
      assert_equal(16, round_price)
      assert_kind_of(Integer, round_price)
    end
  end

  def test_nil_time_raises_argument_error
    assert_raises(ArgumentError) { Shouhizei.rate_on(nil) }
    assert_raises(ArgumentError) { Shouhizei.rate_on(nil, reduced: true) }
    assert_raises(ArgumentError) { Shouhizei.including(price: 100, time: nil) }
  end

  def test_invalid_time_raises_argument_error
    ['2019-09-31', '2019-02-29', '2019-09-31 10:00:00', '2019/09/31', '', ' ', 'foo', '10:00', 20191001, :today].each do |time|
      error = assert_raises(ArgumentError, time.inspect) { Shouhizei.rate_on(time) }
      assert_includes(error.message, time.inspect)
      assert_raises(ArgumentError, time.inspect) { Shouhizei.including(price: 100, time: time) }
    end
  end

  def test_time_string_is_converted_to_tokyo_time
    assert_equal(0.08r, Shouhizei.rate_on('2019-09-30'))
    assert_equal(0.1r, Shouhizei.rate_on('2019-10-01'))
    assert_equal(0.08r, Shouhizei.rate_on('2020-02-29', reduced: true))
    assert_equal(0.08r, Shouhizei.rate_on('2019-09-30 23:59:59'))
    assert_equal(0.08r, Shouhizei.rate_on('2019-09-30T23:59:59+09:00'))
    assert_equal(0.1r, Shouhizei.rate_on('2019-10-01T00:00:00+09:00'))
    assert_equal(0.08r, Shouhizei.rate_on('2019-09-30T14:59:59Z'))
    assert_equal(0.1r, Shouhizei.rate_on('2019-09-30T15:00:00Z'))
    assert_equal(0.08r, Shouhizei.rate_on('2019-10-01T00:00:00+10:00'))
  end

  def test_price_calculation_with_setting_when_use
    Time.zone = 'Asia/Tokyo'
    Timecop.freeze(Time.zone.local(2014, 4, 1)) do
      Shouhizei.config[:rounding] = Shouhizei::RoundUp
      round_down_price = Shouhizei.including(price: 10, rounding: Shouhizei::RoundDown)
      assert_equal(10, round_down_price)
      assert_kind_of(Integer, round_down_price)

      Shouhizei.config[:rounding] = Shouhizei::RoundDown
      round_up_price = Shouhizei.including(price: 10, rounding: Shouhizei::RoundUp)
      assert_equal(11, round_up_price)
      assert_kind_of(Integer, round_up_price)
    end
  end

  def test_price_calculation_with_invalid_rounding
    Time.zone = 'Asia/Tokyo'
    time = Time.zone.local(2014, 4, 1)

    [:up, 'up', :RoundUp, nil].each do |rounding|
      error = assert_raises(ArgumentError) do
        Shouhizei.including(price: 10, time: time, rounding: rounding)
      end
      assert_includes(error.message, rounding.inspect)
    end

    Shouhizei.config[:rounding] = :up
    assert_raises(ArgumentError) { Shouhizei.including(price: 10, time: time) }
  ensure
    Shouhizei.config[:rounding] = Shouhizei::RoundDown
  end

  def test_rounding_constants_are_frozen
    original_rounding = Shouhizei.config[:rounding]
    time = Date.new(2020, 1, 1)

    [Shouhizei::RoundUp, Shouhizei::RoundDown, Shouhizei::Round].each do |rounding|
      assert_predicate(rounding, :frozen?)
    end
    assert_predicate(Shouhizei::ROUNDINGS, :frozen?)

    Shouhizei.config[:rounding] = Shouhizei::RoundDown
    assert_raises(FrozenError) { Shouhizei.config[:rounding].replace('Up') }
    refute_equal(Shouhizei::RoundUp, Shouhizei::RoundDown)
    assert_equal(1, Shouhizei.including(price: 1, time: time, rounding: Shouhizei::RoundDown))

    Shouhizei.config[:rounding] = Shouhizei::RoundUp
    assert_equal(2, Shouhizei.including(price: 1, time: time))
    Shouhizei.config[:rounding] = Shouhizei::Round
    assert_equal(6, Shouhizei.including(price: 5, time: time))
    Shouhizei.config[:rounding] = Shouhizei::RoundDown
    assert_equal(1, Shouhizei.including(price: 1, time: time))
  ensure
    Shouhizei.config[:rounding] = original_rounding
  end
end
