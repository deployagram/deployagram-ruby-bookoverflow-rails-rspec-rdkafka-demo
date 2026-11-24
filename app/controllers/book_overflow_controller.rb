# The BookOverflow HTTP server. GET /BookOverflow/suggestion?email=... asks ClassicBooks for a book, publishes the
# suggestion to Kafka for the reader, and responds with the book. Matches the Node and Java BookOverflow demos.
class BookOverflowController < ActionController::API
  def suggestion
    email = params[:email]
    return render json: { message: "The email parameter is required" }, status: :bad_request if email.blank?

    book = ClassicBooksClient.new(ENV.fetch("CLASSIC_BOOKS_URL")).random_book
    SuggestionPublisher.current.publish(email: email, suggestion: book)
    render json: book
  rescue StandardError => e
    render json: { message: e.message }, status: :internal_server_error
  end
end
