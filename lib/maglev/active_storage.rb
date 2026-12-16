# frozen_string_literal: true

require_relative 'active_storage/serving_blob'

module Maglev
  module ActiveStorage
    extend ActiveSupport::Concern

    included do
      has_one_attached :file

      # Active Storage uploads a newly attached file in its own after_commit callback
      # (registered by has_one_attached above). after_commit callbacks run in reverse
      # order of declaration, so `prepend: true` is what makes this run *after* the
      # upload: without it, file.analyze downloads a key that has no bytes yet and raises
      # ActiveStorage::FileNotFoundError, aborting the chain before the upload happens.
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
