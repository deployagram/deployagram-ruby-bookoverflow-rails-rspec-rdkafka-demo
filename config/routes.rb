Rails.application.routes.draw do
  # BookOverflow: suggests a book for a reader, and publishes the suggestion to Kafka.
  get "/BookOverflow/suggestion", to: "book_overflow#suggestion"
end
