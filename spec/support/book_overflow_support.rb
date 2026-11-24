require "json"
require "logger"
require "net/http"
require "securerandom"
require "uri"
require "puma"
require "avro_turf/messaging"
require "rdkafka"
require "webmock"
require_relative "kafka_stack"

# Shared by the BookOverflow service tests: the Kafka stack and the application server, ClassicBooks as a
# WebMock stub, and a reader that checks the Avro message on the topic.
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

    # Runs once per suite. The Kafka stack and the application server.
    def start
      # Localhost is allowed, so the registry's readiness check still reaches the network.
      WebMock.disable_net_connect!(allow_localhost: true)
      Rdkafka::Config.logger = Logger.new(nil)

      @stack = KafkaStack::Stack.start

      ENV["KAFKA_BROKERS"] = @stack.bootstrap_servers
      ENV["SCHEMA_REGISTRY_URL"] = @stack.schema_registry_url
      ENV["CLASSIC_BOOKS_URL"] = CLASSIC_BOOKS_URL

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

  # Calls BookOverflow over HTTP, as AppA does.
  def get_suggestion(email: nil)
    uri = URI("#{book_overflow_url}/BookOverflow/suggestion")
    uri.query = URI.encode_www_form(email: email) if email
    Net::HTTP.get_response(uri)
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
      return decoded if decoded["email"] == email
    end
    raise "No suggestion for #{email} arrived on #{SuggestionPublisher::TOPIC} within #{timeout}s"
  ensure
    consumer&.close
  end
end
