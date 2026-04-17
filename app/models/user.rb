# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  email                  :string           not null
#  encrypted_password     :string           not null
#  first_name             :string           not null
#  last_name              :string           not null
#  role                   :integer          default("member")
#  avatar_url             :string
#  jti                    :string           not null
#  time_zone              :string           default("UTC")
#  settings               :jsonb            default({})
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_email  (email) UNIQUE
#  index_users_on_jti    (jti) UNIQUE
#

class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher

  devise :database_authenticatable,
         :registerable,
         :recoverable,
         :validatable,
         :trackable,
         :jwt_authenticatable,
         jwt_revocation_strategy: self

  enum :role, { member: 0, admin: 1, super_admin: 2 }

  # Associations
  has_many :memberships, dependent: :destroy
  has_many :projects, through: :memberships
  has_many :owned_projects, class_name: "Project", foreign_key: :owner_id, dependent: :destroy
  has_many :assigned_tasks, class_name: "Task", foreign_key: :assignee_id
  has_many :created_tasks, class_name: "Task", foreign_key: :creator_id
  has_many :notifications, as: :recipient, dependent: :destroy
  has_many :activity_logs, dependent: :nullify

  # Validations
  validates :first_name, presence: true, length: { minimum: 2, maximum: 50 }
  validates :last_name, presence: true, length: { minimum: 2, maximum: 50 }
  validates :email, presence: true, uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP }

  # Callbacks
  before_validation :normalize_email
  after_create :send_welcome_notification

  # Scopes
  scope :active, -> { where(active: true) }
  scope :admins, -> { where(role: [:admin, :super_admin]) }
  scope :recent, -> { order(created_at: :desc) }
  scope :search_by_name, ->(query) { where("first_name ILIKE ? OR last_name ILIKE ? OR email ILIKE ?", "%#{query}%", "%#{query}%", "%#{query}%") }

  # Delegations
  delegate :count, to: :projects, prefix: true

  def full_name
    "#{first_name} #{last_name}"
  end

  def display_name
    full_name.strip.presence || email
  end

  def setting(key, default: nil)
    settings.fetch(key.to_s, default)
  end

  def update_setting(key, value)
    update!(settings: settings.merge(key.to_s => value))
  end

  def avatar_url_or_default
    avatar_url.presence || "https://ui-avatars.com/api/?name=#{URI.encode_www_form_component(full_name)}&background=random"
  end

  private

  def normalize_email
    self.email = email.to_s.downcase.strip
  end

  def send_welcome_notification
    UserMailer.welcome_email(self).deliver_later
  end
end
