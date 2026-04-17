require "rails_helper"

RSpec.describe User, type: :model do
  subject(:user) { build(:user) }

  # Associations
  it { is_expected.to have_many(:memberships).dependent(:destroy) }
  it { is_expected.to have_many(:projects).through(:memberships) }
  it { is_expected.to have_many(:owned_projects).dependent(:destroy) }
  it { is_expected.to have_many(:assigned_tasks) }
  it { is_expected.to have_many(:created_tasks) }

  # Validations
  it { is_expected.to validate_presence_of(:first_name) }
  it { is_expected.to validate_presence_of(:last_name) }
  it { is_expected.to validate_presence_of(:email) }
  it { is_expected.to validate_uniqueness_of(:email).case_insensitive }
  it { is_expected.to validate_length_of(:first_name).is_at_least(2).is_at_most(50) }
  it { is_expected.to validate_length_of(:last_name).is_at_least(2).is_at_most(50) }

  describe "#full_name" do
    it "returns the combined first and last name" do
      user = build(:user, first_name: "John", last_name: "Doe")
      expect(user.full_name).to eq("John Doe")
    end
  end

  describe "email normalization" do
    it "downcases email before saving" do
      user = create(:user, email: "JOHN.DOE@EXAMPLE.COM")
      expect(user.email).to eq("john.doe@example.com")
    end
  end

  describe "#setting" do
    it "returns value from settings hash" do
      user = create(:user, settings: { "theme" => "dark" })
      expect(user.setting(:theme)).to eq("dark")
    end

    it "returns default when key not found" do
      user = create(:user)
      expect(user.setting(:missing_key, default: "default_val")).to eq("default_val")
    end
  end

  describe ".search_by_name" do
    let!(:user_a) { create(:user, first_name: "Alice", last_name: "Smith") }
    let!(:user_b) { create(:user, first_name: "Bob", last_name: "Jones") }

    it "returns users matching first name" do
      expect(User.search_by_name("Alice")).to include(user_a)
    end

    it "returns users matching last name" do
      expect(User.search_by_name("Jones")).to include(user_b)
    end

    it "is case insensitive" do
      expect(User.search_by_name("alice")).to include(user_a)
    end
  end
end

RSpec.describe Project, type: :model do
  # Associations
  it { is_expected.to belong_to(:owner).class_name("User") }
  it { is_expected.to have_many(:memberships).dependent(:destroy) }
  it { is_expected.to have_many(:tasks).dependent(:destroy) }

  # Validations
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_length_of(:name).is_at_least(3).is_at_most(100) }

  describe "#completion_percentage" do
    let(:project) { create(:project) }

    it "returns 0 when no tasks" do
      expect(project.completion_percentage).to eq(0)
    end

    it "calculates correct percentage" do
      owner = project.owner
      create_list(:task, 2, :done, project: project, creator: owner)
      create_list(:task, 2, project: project, creator: owner)
      expect(project.completion_percentage).to eq(50.0)
    end
  end

  describe "#member?" do
    let(:project) { create(:project) }
    let(:user)    { create(:user) }

    it "returns true for owner" do
      expect(project.member?(project.owner)).to be true
    end

    it "returns true for added member" do
      project.add_member(user)
      expect(project.member?(user)).to be true
    end

    it "returns false for non-member" do
      expect(project.member?(user)).to be false
    end
  end

  describe "#add_member" do
    let(:project) { create(:project) }
    let(:user)    { create(:user) }

    it "creates a membership" do
      expect { project.add_member(user) }.to change(Membership, :count).by(1)
    end

    it "returns false if already a member" do
      project.add_member(user)
      expect(project.add_member(user)).to be false
    end
  end
end

RSpec.describe Task, type: :model do
  # Associations
  it { is_expected.to belong_to(:project) }
  it { is_expected.to belong_to(:creator).class_name("User") }
  it { is_expected.to belong_to(:assignee).class_name("User").optional }
  it { is_expected.to have_many(:subtasks).dependent(:destroy) }

  # Validations
  it { is_expected.to validate_presence_of(:title) }
  it { is_expected.to validate_length_of(:title).is_at_least(3).is_at_most(255) }

  describe "#overdue?" do
    it "returns true when due date has passed and not done" do
      task = build(:task, :overdue)
      expect(task.overdue?).to be true
    end

    it "returns false when done even if due date passed" do
      task = build(:task, due_date: 3.days.ago, status: :done)
      expect(task.overdue?).to be false
    end
  end

  describe "#completion_percentage" do
    let(:project) { create(:project) }
    let(:owner)   { project.owner }
    let(:task)    { create(:task, project: project, creator: owner) }

    context "with no subtasks" do
      it "returns 100 when done" do
        task.update!(status: :done, completed_at: Time.current)
        expect(task.completion_percentage).to eq(100)
      end

      it "returns 0 when not done" do
        expect(task.completion_percentage).to eq(0)
      end
    end

    context "with subtasks" do
      before do
        create_list(:task, 3, project: project, creator: owner, parent: task)
        task.subtasks.first.update!(status: :done, completed_at: Time.current)
      end

      it "calculates from subtask completion" do
        expect(task.completion_percentage).to be_within(0.1).of(33.33)
      end
    end
  end

  describe "#add_tag / #remove_tag" do
    let(:task) { create(:task, project: create(:project), creator: create(:user)) }

    it "adds a tag" do
      task.add_tag("backend")
      expect(task.tags).to include("backend")
    end

    it "removes a tag" do
      task.add_tag("backend")
      task.remove_tag("backend")
      expect(task.tags).not_to include("backend")
    end

    it "normalizes tags to lowercase" do
      task.add_tag("BackEnd")
      expect(task.tags).to include("backend")
    end

    it "does not add duplicate tags" do
      task.add_tag("backend")
      task.add_tag("backend")
      expect(task.tags.count("backend")).to eq(1)
    end
  end
end
