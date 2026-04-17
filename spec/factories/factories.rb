FactoryBot.define do
  factory :user do
    first_name { Faker::Name.first_name }
    last_name  { Faker::Name.last_name }
    email      { Faker::Internet.unique.email }
    password   { "Password123!" }
    role       { :member }
    time_zone  { "UTC" }

    trait :admin do
      role { :admin }
    end

    trait :super_admin do
      role { :super_admin }
    end

    trait :with_projects do
      after(:create) do |user|
        create_list(:project, 3, owner: user)
      end
    end
  end

  factory :project do
    name        { Faker::App.name }
    description { Faker::Lorem.paragraph }
    status      { :active }
    visibility  { :private }
    color       { "#6366f1" }
    due_date    { 30.days.from_now }
    owner

    trait :public do
      visibility { :public }
    end

    trait :archived do
      status { :archived }
    end

    trait :with_tasks do
      after(:create) do |project|
        create_list(:task, 5, project: project, creator: project.owner)
      end
    end

    trait :overdue do
      due_date { 5.days.ago }
    end
  end

  factory :task do
    title           { Faker::Lorem.sentence(word_count: 4) }
    description     { Faker::Lorem.paragraph }
    status          { :todo }
    priority        { :medium }
    due_date        { 7.days.from_now }
    estimated_hours { rand(1..8) }
    project
    creator { association :user }

    trait :high_priority do
      priority { :high }
    end

    trait :urgent do
      priority { :urgent }
    end

    trait :done do
      status { :done }
      completed_at { Time.current }
    end

    trait :overdue do
      due_date { 3.days.ago }
      status   { :in_progress }
    end

    trait :assigned do
      assignee { association :user }
    end

    trait :with_subtasks do
      after(:create) do |task|
        create_list(:task, 3, project: task.project, creator: task.creator, parent: task)
      end
    end
  end

  factory :membership do
    user
    project
    role { :contributor }

    trait :admin do
      role { :admin }
    end

    trait :owner do
      role { :owner }
    end
  end
end
