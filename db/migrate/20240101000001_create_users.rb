class CreateUsers < ActiveRecord::Migration[7.1]
  def change
    create_table :users do |t|
      ## Database authenticatable
      t.string :email,              null: false, default: ""
      t.string :encrypted_password, null: false, default: ""

      ## Recoverable
      t.string   :reset_password_token
      t.datetime :reset_password_sent_at

      ## Trackable
      t.integer  :sign_in_count, default: 0, null: false
      t.datetime :current_sign_in_at
      t.datetime :last_sign_in_at
      t.string   :current_sign_in_ip
      t.string   :last_sign_in_ip

      ## Profile
      t.string  :first_name,  null: false
      t.string  :last_name,   null: false
      t.integer :role,        default: 0
      t.string  :avatar_url
      t.string  :time_zone,   default: "UTC"
      t.jsonb   :settings,    default: {}
      t.boolean :active,      default: true

      ## JWT
      t.string :jti, null: false

      t.timestamps
    end

    add_index :users, :email,                unique: true
    add_index :users, :reset_password_token, unique: true
    add_index :users, :jti,                  unique: true
    add_index :users, :role
    add_index :users, :settings, using: :gin
  end
end
