# frozen_string_literal: true

module ::DiscourseFlagBlock
  class Engine < ::Rails::Engine
    engine_name "discourse-flag-block"
    isolate_namespace DiscourseFlagBlock
    config.autoload_paths << File.join(config.root, "lib")
  end
end
