# Deployagram Ruby BookOverflow demo (Rails, RSpec, rdkafka)

The BookOverflow app as a Rails API. `GET /BookOverflow/suggestion?email=...` asks ClassicBooks for a book, publishes
the suggestion to Kafka as an Avro message (`SuppliedSuggestionsTopic`, schema in `schemas/com/...`, registered with the
Confluent Schema Registry), and responds with the book. Publishing uses rdkafka and avro_turf.

## Deployagram instrumentation

The test does not route through a Proxy. It records:

| Call | How it is recorded |
|---|---|
| AliceA -> BookOverflow | The test records its own call (`spec/support/book_overflow_support.rb`) |
| BookOverflow -> ClassicBooks | `Deployagram::WebMock.record`, which logs the stubbed call |
| BookOverflow -> Kafka | `Deployagram::Kafka.record_produced`, with the partition and offset of the message the test reads back from the topic (`record_suggestion_produced`) |

The application has no instrumentation and no test hooks. The test reads the suggestion back from the topic after the
request, and records it with the offset the broker gave it.

## Run

```bash
bundle install
bundle exec rspec
```

Docker must be running. The run starts Kafka and the Schema Registry on the `deployagram` network, configures the
Collector to use them, and removes them afterwards. Ports come from the free ports at the time of the run.

## Status

- [x] `bundle exec rspec` passes 2 of 2.
- [x] The Collector records the HTTP calls and the produced record under each example's marker.
- [ ] Pipeline.

## License Files

You will need to obtain a license to be able to use Deployagram. This can be done through the deployagram.com site.
