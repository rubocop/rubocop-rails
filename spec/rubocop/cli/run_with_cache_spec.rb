# frozen_string_literal: true

RSpec.describe RuboCop::CLI, '#run', :isolated_environment do
  include_context 'cli spec behavior'

  before do
    create_file('.rubocop.yml', 'plugins: [rubocop-rails]')
    create_file('db/migrate/change_users.rb', <<~RUBY)
      def change
        remove_index :users, :name
        add_column :users, :bio, :text, null: false
      end
    RUBY
  end

  def inspect_with_adapter(cop, adapter)
    create_file('config/database.yml', "development:\n  adapter: #{adapter}")
    described_class.new.run(['--cache', 'true', '--only', cop, 'db/migrate/change_users.rb'])
  end

  it 'rechecks combinable alterations after switching to MySQL' do
    expect(inspect_with_adapter('Rails/BulkChangeTable', 'postgresql')).to eq(0)
    expect(inspect_with_adapter('Rails/BulkChangeTable', 'mysql2')).to eq(1)
    expect($stdout.string.include?('Rails/BulkChangeTable:')).to be(true)
  end

  it 'rechecks text columns after switching to PostgreSQL' do
    expect(inspect_with_adapter('Rails/NotNullColumn', 'mysql2')).to eq(0)
    expect(inspect_with_adapter('Rails/NotNullColumn', 'postgresql')).to eq(1)
    expect($stdout.string.include?('Rails/NotNullColumn:')).to be(true)
  end
end
