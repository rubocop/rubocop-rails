# frozen_string_literal: true

module RuboCop
  module Cop
    # A mixin to extend cops in order to determine the database type.
    #
    # This module automatically detect an adapter from `development` environment
    # in `config/database.yml` or the environment variable `DATABASE_URL`
    # when the `Database` option is not set.
    module DatabaseTypeResolvable
      DATABASE_YML = 'config/database.yml'
      MYSQL = 'mysql'
      POSTGRESQL = 'postgresql'

      def database
        cop_config['Database'] || database_from_yaml || database_from_env
      end

      def external_dependency_checksum
        return if cop_config['Database']

        checksum = Digest::SHA1.new
        checksum.file(DATABASE_YML) if File.file?(DATABASE_YML)
        checksum << database_from_env.to_s
        checksum.hexdigest
      end

      private

      def database_from_yaml
        return unless database_yaml

        case database_adapter
        when 'mysql2', 'trilogy'
          MYSQL
        when 'postgresql', 'postgis'
          POSTGRESQL
        end
      end

      def database_from_env
        url = ENV.fetch('DATABASE_URL', '')
        return if url.blank?

        case url
        when %r{\A(mysql2|trilogy)://}
          MYSQL
        when %r{\Apostgres(ql)?://}
          POSTGRESQL
        end
      end

      def database_yaml(environment = 'development')
        return unless File.exist?(DATABASE_YML)

        yaml = if YAML.respond_to?(:unsafe_load_file)
                 YAML.unsafe_load_file(DATABASE_YML)
               else
                 YAML.load_file(DATABASE_YML)
               end
        return unless yaml.is_a? Hash

        config = yaml[environment]
        return unless config.is_a?(Hash)

        config
      rescue Psych::SyntaxError
        # noop
      end

      def database_adapter
        database_yaml['adapter'] || database_yaml('shared')&.dig('adapter') || nested_database_adapter
      end

      def nested_database_adapter
        nested_config = database_yaml.values.first
        nested_config['adapter'] if nested_config.is_a?(Hash)
      end
    end
  end
end
