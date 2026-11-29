class AddEmailAndAccessTokenToVouchers < ActiveRecord::Migration[7.2]
  # Lightweight model so the migration doesn't depend on app code
  class MigrationVoucher < ActiveRecord::Base
    self.table_name = "vouchers"
  end

  def up
    add_column :vouchers, :email, :string
    add_column :vouchers, :access_token, :string

    # Existing vouchers: copy the buyer's account email and give each a link
    execute <<~SQL
      UPDATE vouchers SET email = users.email FROM users WHERE users.id = vouchers.user_id
    SQL
    MigrationVoucher.where(access_token: nil).find_each do |voucher|
      voucher.update_columns(access_token: SecureRandom.base58(24))
    end

    add_index :vouchers, :access_token, unique: true
  end

  def down
    remove_index :vouchers, :access_token
    remove_column :vouchers, :access_token
    remove_column :vouchers, :email
  end
end
