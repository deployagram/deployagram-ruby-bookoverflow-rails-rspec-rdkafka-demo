require "avro_turf/messaging"
require "rdkafka"

# Publishes suggestions to Kafka as Avro messages. The schema is registered under the topic's value subject, and
# each message is encoded with the schema's id.
class SuggestionPublisher
  TOPIC = "SuppliedSuggestionsTopic".freeze
  SCHEMAS_PATH = Rails.root.join("schemas").to_s.freeze

  # Called with each delivery report once the broker has acknowledged the record. The application does not use it;
  # a test can set it to observe each record.
  class << self
    attr_accessor :on_acknowledged

    def current
      @current ||= new(brokers: ENV.fetch("KAFKA_BROKERS"), registry_url: ENV.fetch("SCHEMA_REGISTRY_URL"))
    end

    # Closes the producer, and forgets it, so the next call builds a new one.
    def reset!
      @current&.close
      @current = nil
    end
  end

  def initialize(brokers:, registry_url:)
    @brokers = brokers
    @registry_url = registry_url
  end

  def publish(email:, suggestion:)
    value = messaging.encode(
      { "email" => email, "suggestion" => suggestion },
      schema_name: "DontForgetMessage",
      namespace: "com.deployagram.demo.quarkus.avro",
      subject: "#{TOPIC}-value",
    )
    report = producer.produce(topic: TOPIC, payload: value).wait(max_wait_timeout_ms: 15_000)
    self.class.on_acknowledged&.call(report)
    report
  end

  def close
    @producer&.close
    @producer = nil
  end

  private

  def messaging
    @messaging ||= AvroTurf::Messaging.new(registry_url: @registry_url, schemas_path: SCHEMAS_PATH,
                                           logger: Logger.new(nil))
  end

  def producer
    @producer ||= Rdkafka::Config.new("bootstrap.servers" => @brokers).producer
  end
end
