RSpec.describe "BookOverflowTest" do
  let(:email) { "reader@deployagram.com" }

  it "returnsASuggestionAndPublishesItToKafka" do
    response = when_a_suggestion_is_requested_for(email)

    then_the_response_is_ok_with_the_book(response)
    then_the_suggestion_is_on_the_topic_for(email)
  end

  it "rejectsARequestWithoutAnEmail" do
    response = when_a_suggestion_is_requested_without_an_email

    then_the_response_is_bad_request(response)
  end

  def when_a_suggestion_is_requested_for(address)
    get_suggestion(email: address)
  end

  def when_a_suggestion_is_requested_without_an_email
    get_suggestion
  end

  def then_the_response_is_ok_with_the_book(response)
    expect(response.code).to eq("200")
    expect(JSON.parse(response.body)["name"]).to eq(BookOverflowSupport::BOOK["name"])
  end

  def then_the_suggestion_is_on_the_topic_for(address)
    message = read_suggestion_for(address)
    expect(message["suggestion"]["name"]).to eq(BookOverflowSupport::BOOK["name"])
    expect(message["suggestion"]["authors"]).to eq(BookOverflowSupport::BOOK["authors"])
  end

  def then_the_response_is_bad_request(response)
    expect(response.code).to eq("400")
  end
end
