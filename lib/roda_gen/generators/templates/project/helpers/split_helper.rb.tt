# frozen_string_literal: true

module SplitHelper
  module InstanceMethods
    include Split::Helper

    # Split::Helper reads a bare Rails-style params, Roda has them on the request
    def params = request.params

    def ab_test(metric_descriptor, control = nil, *alternatives, &)
      return control unless consented?(:analytics)

      super
    end

    def ab_finished(metric_descriptor, options = { reset: true })
      return unless consented?(:analytics)

      super
    end
  end
end
