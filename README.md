# Shouhizei

[![test](https://github.com/colorbox/shouhizei/actions/workflows/test.yml/badge.svg)](https://github.com/colorbox/shouhizei/actions/workflows/test.yml)

This gem support to calculate Japan consumption tax

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'shouhizei'
```

And then execute:

    $ bundle

Or install it yourself as:

    $ gem install shouhizei

## Usage

You can get Japanese consumption tax rate like below.

```ruby
require 'shouhizei'

Time.zone = 'Asia/Tokyo' # Outside Rails, set Time.zone before calling Time.zone.local

Shouhizei.rate_on(Time.zone.local(1989, 3, 31))
 => (0/1)

Shouhizei.rate_on(Time.zone.local(1989, 4, 1))
 => (3/100)

Shouhizei.rate_on(Time.zone.local(1997, 4, 1))
 => (1/20)

Shouhizei.rate_on(Time.zone.local(2014, 4, 1))
 => (2/25)

Shouhizei.rate_on(Time.zone.local(2019, 10, 1))
 => (1/10)

Shouhizei.rate_on(Time.zone.local(2019, 10, 1), reduced: true) # Return reduced tax rate
 => (2/25)

Shouhizei.rate_on # Returns the current consumption tax
 => (1/10)
```

`reduced` must be `true` or `false`. Any other value (e.g. `'false'`, `0` or `nil`) raises `ArgumentError`.

This considers local timezone and changes to `'Asia/Tokyo'` by using `ActiveSupport::TimeWithZone#in_time_zone` .

```ruby
> Time.zone = 'Asia/Tokyo'
=> "Asia/Tokyo"
> Shouhizei.rate_on(Time.zone.local(1989, 3, 31, 10, 0, 0))
=> (0/1)
> Time.zone = 'Hawaii'
=> "Hawaii"
> Shouhizei.rate_on(Time.zone.local(1989, 3, 31, 10, 0, 0)) # 1989-04-01 05:00:00 in Japan
=> (3/100)
```

Calculation tax included price.
Return value class is Integer.
```ruby
Shouhizei.including(price: 100, time: Time.zone.local(2014, 4, 1))
 => 108 # return value class is Integer

Shouhizei.including(price: 100, time: Time.zone.local(2019, 10, 1), reduced: true)
 => 108 # return value with reduced tax in Integer
```

Configuration how to deal fraction round up, round down or round off.
Default is round down.
```ruby
Shouhizei.config[:rounding] = Shouhizei::RoundUp
Shouhizei.including(price: 10, time: Time.zone.local(2014, 4, 1))
 => 11

Shouhizei.config[:rounding] = Shouhizei::RoundDown
Shouhizei.including(price: 10, time: Time.zone.local(2014, 4, 1))
 => 10

Shouhizei.config[:rounding] = Shouhizei::Round
Shouhizei.including(price: 15, time: Time.zone.local(2014, 4, 1))
 => 16
```

You can use rounding option when use `including` method.
```ruby
Shouhizei.config[:rounding] = Shouhizei::RoundUp
Shouhizei.including(price: 10, time: Time.zone.local(2014, 4, 1), rounding: Shouhizei::RoundDown)
 => 10

Shouhizei.config[:rounding] = Shouhizei::RoundDown
Shouhizei.including(price: 10, time: Time.zone.local(2014, 4, 1), rounding: Shouhizei::RoundUp)
 => 11
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake test` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and tags, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/colorbox/shouhizei. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [Contributor Covenant](http://contributor-covenant.org) code of conduct.

## License

The gem is available as open source under the terms of the [MIT License](http://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the Shouhizei project’s codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/colorbox/shouhizei/blob/master/CODE_OF_CONDUCT.md).
