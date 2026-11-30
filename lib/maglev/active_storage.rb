# frozen_string_literal: true

require_relative 'active_storage/serving_blob'

module Maglev
  module ActiveStorage
    extend ActiveSupport::Concern

    included do
      has_one_attached :file

      # Must run *after* Active Storage's own after_commit callback (registered
      # by has_one_attached above), which is what actually uploads the file.
      # `prepend: true` gives that order under both settings of
      # run_after_transaction_callbacks_in_order_defined: with the legacy
      # (reverse) order -- load_defaults < 7.1 -- the prepended callback runs
      # last; with in-order callbacks Rails forces prepend itself and runs them
      # in definition order. Without it, legacy-order apps analyze the file
      # before it exists and raise ActiveStorage::FileNotFoundError.
      after_commit :save_metadata_now, on: :create, prepend: true

      delegate :url, :download, to: :file
    end

    private

    # rubocop:disable Metrics/AbcSize
    def save_metadata_now
      file.analyze if file.attached?
      update(
        filename: file.filename.to_s,
        content_type: file.content_type,
        byte_size: file.byte_size,
        height: file.metadata['height'],
        width: file.metadata['width']
      )
    end
    # rubocop:enable Metrics/AbcSize

    module ClassMethods
      def optimized
        all.with_attached_file
      end
    end
  end
end
