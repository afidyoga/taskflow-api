class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    raise Pundit::NotAuthorizedError, "must be logged in" unless user

    @user = user
    @record = record
  end

  def index? = false
  def show? = false
  def create? = false
  def update? = false
  def destroy? = false

  class Scope
    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      raise NotImplementedError, "#{self.class} has not implemented method '#{__method__}'"
    end

    private

    attr_reader :user, :scope
  end
end

class ProjectPolicy < ApplicationPolicy
  def index? = true
  def show? = record.member?(user) || record.public?
  def create? = user.present?
  def update? = owner? || admin_member?
  def destroy? = owner? || user.admin?
  def archive? = owner? || admin_member?

  class Scope < Scope
    def resolve
      scope.visible_to(user)
    end
  end

  private

  def owner?
    record.owner == user
  end

  def admin_member?
    record.memberships.exists?(user: user, role: [:admin, :owner])
  end
end

class TaskPolicy < ApplicationPolicy
  delegate :project, to: :record

  def index? = project.member?(user)
  def show? = project.member?(user)
  def create? = project.member?(user)
  def update? = project.member?(user) && (creator? || assignee? || project_admin?)
  def destroy? = creator? || project_admin? || user.admin?

  private

  def creator?
    record.creator == user
  end

  def assignee?
    record.assignee == user
  end

  def project_admin?
    project.memberships.exists?(user: user, role: [:admin, :owner])
  end
end
