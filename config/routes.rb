# frozen_string_literal: true

DiscourseFlagBlock::Engine.routes.draw do
  namespace :api do
    namespace :v1 do
      %w[users topics posts].each do |kind|
        get "blocked_#{kind}" => "blocks#index", defaults: { kind: kind, format: :json }
        post "blocked_#{kind}" => "blocks#create", defaults: { kind: kind, format: :json }
        delete "blocked_#{kind}/:id" => "blocks#destroy",
               defaults: {
                 kind: kind,
                 format: :json,
               }
      end
    end
  end
end

Discourse::Application.routes.draw do
  mount DiscourseFlagBlock::Engine, at: "/flag-block"
end
