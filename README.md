# BookOverflow demo (Rails, RSpec, rdkafka)

A Rails API. `GET /BookOverflow/suggestion?email=...` asks ClassicBooks for a book, publishes a suggestion for the reader
to a Kafka topic as an Avro message, and responds with the book. The schema is registered in the Confluent Schema
Registry. The service tests stub ClassicBooks with WebMock and start a Kafka broker and a Schema Registry in Docker.

## Run the tests

Docker must be running.

```bash
bundle install
bundle exec rspec
```
