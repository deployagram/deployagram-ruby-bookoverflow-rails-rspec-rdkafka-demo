require "json"
require "net/http"
require "securerandom"
require "uri"
require "puma"
require "avro_turf/messaging"
require "rdkafka"
require "webmock"
require "deployagram/inbound"

# Shared by the BookOverflow service tests: the Kafka stack and the application server, ClassicBooks as a
# WebMock stub, the recorded inbound call, and a reader that checks the Avro message on the topic.
module BookOverflowSupport
  APP_PORT = 8082
  CLASSIC_BOOKS_URL = "http://classicbooks:8080".freeze
  BOOK = {
    "name" => "Pride and Prejudice",
    "edition" => "Penguin Classics",
    "format" => "Paperback",
    "authors" => ["Jane Austen"],
  }.freeze

  class << self
    attr_reader :stack, :server

    # Runs once per suite. The Kafka stack, the Collector configuration, the recorders and the application server.
    def start
      # Localhost is allowed, so the Collector and the registry's readiness check still reach the network.
      WebMock.disable_net_connect!(allow_localhost: true)
      Rdkafka::Config.logger = Logger.new(nil)

      logger = Deployagram::RSpec.suite.environment.logger_client
      @stack = Deployagram::Kafka::Stack.start_for(logger)

      ENV["KAFKA_BROKERS"] = @stack.bootstrap_servers
      ENV["SCHEMA_REGISTRY_URL"] = @stack.schema_registry_url
      ENV["CLASSIC_BOOKS_URL"] = CLASSIC_BOOKS_URL

      Deployagram::WebMock.record(logger, caller: "BookOverflow", callees: { "classicbooks:8080" => "ClassicBooks" })

      @server = Puma::Server.new(Rails.application, Puma::Events.new, { min_threads: 1, max_threads: 4 })
      @server.add_tcp_listener("0.0.0.0", APP_PORT)
      @server.run
    end

    def stop
      @server&.stop(true)
      SuggestionPublisher.reset!
      @stack&.stop
    end

    def stub_classic_books
      WebMock.stub_request(:get, "#{CLASSIC_BOOKS_URL}/ClassicBooks/random")
             .to_return(status: 200, body: BOOK.to_json, headers: { "Content-Type" => "application/json" })
    end
  end

  def book_overflow_url
    "http://localhost:#{BookOverflowSupport::APP_PORT}"
  end

  # Calls BookOverflow over HTTP, as AliceA does, and records that call, since no Proxy sees it.
  def get_suggestion(email: nil)
    uri = URI("#{book_overflow_url}/BookOverflow/suggestion")
    uri.query = URI.encode_www_form(email: email) if email
    Deployagram::Inbound.call(Deployagram::RSpec.suite.environment.logger_client, caller: "ORG_ctm_01m1q5r0gwedsnynkkgtwywrxj:AliceA", callee: "BookOverflow",
                              uri: uri)
  end

  # Reads the Avro messages on the suggestions topic until one for the email arrives, and returns it decoded.
  def read_suggestion_for(email, timeout: 30)
    consumer = Rdkafka::Config.new(
      "bootstrap.servers" => BookOverflowSupport.stack.bootstrap_servers,
      "group.id" => "book-overflow-tests-#{SecureRandom.hex(4)}",
      "auto.offset.reset" => "earliest",
    ).consumer
    consumer.subscribe(SuggestionPublisher::TOPIC)
    messaging = AvroTurf::Messaging.new(registry_url: BookOverflowSupport.stack.schema_registry_url,
                                        schemas_path: Rails.root.join("schemas").to_s, logger: Logger.new(nil))
    deadline = Time.now + timeout
    while Time.now < deadline
      message = consumer.poll(1000)
      next unless message

      decoded = messaging.decode(message.payload)
      next unless decoded["email"] == email

      record_suggestion_produced(message)
      return decoded
    end
    raise "No suggestion for #{email} arrived on #{SuggestionPublisher::TOPIC} within #{timeout}s"
  ensure
    consumer&.close
  end

  # Records the message as BookOverflow's produced record, with the partition and offset the broker gave it. The
  # reader finds it after the request, so the record reaches the Collector after the call it belongs to.
  def record_suggestion_produced(message)
    Deployagram::Kafka.record_produced(Deployagram::RSpec.suite.environment.logger_client,
                                       producing_app: "BookOverflow", topic: SuggestionPublisher::TOPIC,
                                       partition: message.partition, offset: message.offset)
  end
end
