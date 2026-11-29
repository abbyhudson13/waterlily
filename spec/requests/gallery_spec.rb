require "rails_helper"

RSpec.describe "Gallery page", type: :request do
  it "is linked from the menu" do
    get root_path

    expect(response.body).to include(%(href="#{gallery_path}"))
  end

  it "shows every photo in the gallery folder with a full-size link" do
    photos = Dir[Rails.root.join("app/assets/images/gallery/*.jpg")]

    get gallery_path

    expect(response).to be_successful
    expect(response.body.scan("data-gallery-item=").size).to eq(photos.size)
  end
end
