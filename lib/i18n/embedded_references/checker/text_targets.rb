# frozen_string_literal: true

module I18n
  module EmbeddedReferences
    class Checker
      # Decides whether a transform can be applied to a reference, following
      # aliases (`"${other}"` and YAML symbols, which I18n resolves as keys) to
      # the value the runtime would end up with.
      module TextTargets
        private

        # Describes what the key resolves to when it is not text; nil when it
        # is. Missing keys and cycles are nil too: they are reported on their own.
        def non_text_target(locale, key, seen = [])
          found = source_of(locale, key)
          return if found.nil? || seen.include?(key)

          seen += [key]
          return non_text_scope(locale, children_of(found, key), seen) if scope?(found, key)

          non_text_value(locale, keys_of(found, create: false)[key], seen)
        end

        # A pluralization hash is fine as long as every entry is text, since
        # `count` may pick any of them.
        def non_text_scope(locale, children, seen)
          return 'a hash or array' unless Transforms.pluralization?(children)

          target = children.each_value.map { |value| non_text_value(locale, value, seen) }.compact.first
          target && "a pluralization hash containing #{target}"
        end

        def non_text_value(locale, value, seen)
          case value
          when Symbol then non_text_target(locale, value.to_s, seen)
          when String
            reference, whole = scan(value).first
            non_text_target(locale, reference.key, seen) if whole
          when Array then 'a hash or array'
          else "a value that is not text (#{value.class})"
          end
        end

        # Values under the scope by their key relative to it, so a nested hash
        # shows up as `one.a`.
        def children_of(locale, scope)
          prefix = "#{scope}."
          keys_of(locale, create: false).select { |key, _| key.start_with?(prefix) }
                                        .transform_keys { |key| key.delete_prefix(prefix) }
        end
      end
    end
  end
end
