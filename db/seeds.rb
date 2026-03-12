# Run with: bin/rails db:seed
# Or reset everything: bin/rails db:reset

# frozen_string_literal: true

puts "🌱 Starting seed process..."
puts "⚠️  This will clear existing data!"

connection = ActiveRecord::Base.connection

# -------------------------------------------------
# CLEANUP
# -------------------------------------------------

puts "\n🧹 Cleaning up existing data..."

AnnouncementDelivery.delete_all
AnnouncementTarget.delete_all
SchoolAnnouncement.delete_all

connection.execute("TRUNCATE students_parents RESTART IDENTITY CASCADE")
connection.execute("TRUNCATE students_classes RESTART IDENTITY CASCADE")

Student.delete_all
Parent.delete_all
Klass.delete_all
User.delete_all
School.delete_all

puts "✅ Cleanup complete"

# -------------------------------------------------
# CREATE SCHOOLS
# -------------------------------------------------

puts "\n🏫 Creating schools..."

schools_data = 3.times.map do |i|
  {
    name: "School #{i + 1}",
    registration_number: 1000 + i,
    created_at: Time.current,
    updated_at: Time.current
  }
end

School.insert_all!(schools_data)
schools = School.pluck(:id)

puts "✅ Created #{schools.count} schools"

# -------------------------------------------------
# USERS
# -------------------------------------------------

puts "\n👤 Creating coordinators..."

users = schools.map do |school_id|
  {
    name: "Coordinator #{school_id}",
    role: "coordinator",
    school_id: school_id,
    created_at: Time.current,
    updated_at: Time.current
  }
end

User.insert_all!(users)

puts "✅ Created #{User.count} users"

# -------------------------------------------------
# CLASSES
# -------------------------------------------------

puts "\n📚 Creating classes..."

classes_per_school = [ 17, 17, 16 ]
klasses_data = []

schools.each_with_index do |school_id, idx|
  classes_per_school[idx].times do |i|
    grade = (i % 12) + 1
    section = ('A'.ord + (i / 12)).chr

    klasses_data << {
      code: "Grade #{grade}#{section}",
      school_id: school_id,
      created_at: Time.current,
      updated_at: Time.current
    }
  end
end

Klass.insert_all!(klasses_data)

klasses = Klass.pluck(:id, :school_id)

puts "✅ Created #{Klass.count} classes"

# -------------------------------------------------
# STUDENTS
# -------------------------------------------------

puts "\n👨‍🎓 Creating students..."

students_per_school = [ 3334, 3333, 3333 ]
students_data = []

schools.each_with_index do |school_id, idx|
  students_per_school[idx].times do |i|
    students_data << {
      name: "Student #{school_id}-#{i + 1}",
      school_id: school_id,
      created_at: Time.current,
      updated_at: Time.current
    }
  end
end

Student.insert_all!(students_data)

student_ids = Student.pluck(:id, :school_id)

puts "✅ Created #{Student.count} students"

# -------------------------------------------------
# STUDENTS_CLASSES JOIN
# -------------------------------------------------

puts "\n🔗 Assigning students to classes..."

classes_by_school = klasses.group_by { |_, school_id| school_id }

students_classes_rows = []

student_ids.each do |student_id, school_id|
  available_classes = classes_by_school[school_id].map(&:first)

  rand(1..3).times do
    students_classes_rows << {
      student_id: student_id,
      class_id: available_classes.sample
    }
  end
end


students_classes_rows.each_slice(1000) do |batch|
  values = batch.map do |row|
    "(#{row[:student_id]}, #{row[:class_id]})"
  end.join(", ")

  connection.execute(
    "INSERT INTO students_classes (student_id, class_id) VALUES #{values}"
  )
end

puts "✅ Students assigned to classes"

# -------------------------------------------------
# PARENTS
# -------------------------------------------------

puts "\n👪 Creating parents..."

parents_data = 15_000.times.map do |i|
  {
    name: "Parent #{i + 1}",
    created_at: Time.current,
    updated_at: Time.current
  }
end

Parent.insert_all!(parents_data)

parent_ids = Parent.pluck(:id)

puts "✅ Created #{Parent.count} parents"

# -------------------------------------------------
# STUDENTS_PARENTS JOIN
# -------------------------------------------------

puts "\n🔗 Linking parents to students..."

student_only_ids = student_ids.map(&:first)

students_parents_rows = []

parent_ids.each do |parent_id|
  rand(1..3).times do
    students_parents_rows << {
      parents_id: parent_id,
      student_id: student_only_ids.sample
    }
  end
end

students_parents_rows.each_slice(1000) do |batch|
  values = batch.map do |row|
    "(#{row[:parents_id]}, #{row[:student_id]})"
  end.join(", ")

  connection.execute(
    "INSERT INTO students_parents (parents_id, student_id) VALUES #{values}"
  )
end

puts "✅ Parents linked to students"

# -------------------------------------------------
# ANNOUNCEMENTS
# -------------------------------------------------

puts "\n📢 Creating announcements..."

announcement_rows = []

schools.each do |school_id|
  announcement_rows << {
    school_id: school_id,
    content: "Welcome announcement",
    status: "approved",
    created_at: Time.current,
    updated_at: Time.current
  }

  announcement_rows << {
    school_id: school_id,
    content: "Class update",
    status: "approved",
    created_at: Time.current,
    updated_at: Time.current
  }

  announcement_rows << {
    school_id: school_id,
    content: "Personal notification",
    status: "approved",
    created_at: Time.current,
    updated_at: Time.current
  }

  announcement_rows << {
    school_id: school_id,
    content: "Pending approval",
    status: "created",
    created_at: Time.current,
    updated_at: Time.current
  }
end

SchoolAnnouncement.insert_all!(announcement_rows)

puts "✅ Created #{SchoolAnnouncement.count} announcements"

# -------------------------------------------------
# SUMMARY
# -------------------------------------------------

puts "\n" + "=" * 60
puts "🎉 SEED COMPLETE!"
puts "=" * 60

puts "Schools:              #{School.count}"
puts "Users:                #{User.count}"
puts "Classes:              #{Klass.count}"
puts "Students:             #{Student.count}"
puts "Parents:              #{Parent.count}"
puts "Announcements:        #{SchoolAnnouncement.count}"

puts "=" * 60
