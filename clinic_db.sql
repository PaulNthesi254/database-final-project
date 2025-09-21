-- clinic_db.sql
-- Clinic Booking System schema for MySQL (InnoDB)
-- Includes: patients, doctors, specialties, doctor_specialties,
-- appointments, rooms, prescriptions, medications, prescription_items, users, roles
-- Run: source clinic_db.sql  OR  mysql -u user -p < clinic_db.sql

DROP DATABASE IF EXISTS clinic_db;
CREATE DATABASE clinic_db CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE clinic_db;

-- Ensure InnoDB (for FK support)
SET default_storage_engine = InnoDB;


-- Roles & Users (clinic staff / admin)

CREATE TABLE roles (
  role_id INT AUTO_INCREMENT PRIMARY KEY,
  role_name VARCHAR(50) NOT NULL UNIQUE,
  description VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE users (
  user_id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(60) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL, -- store salted hash (e.g. bcrypt) in production
  email VARCHAR(150) UNIQUE,
  full_name VARCHAR(150),
  role_id INT NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles(role_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Patients

CREATE TABLE patients (
  patient_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  date_of_birth DATE,
  gender ENUM('Male','Female','Other') DEFAULT 'Other',
  phone VARCHAR(30),
  email VARCHAR(150),
  address VARCHAR(255),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE (email, phone) -- combination unique (either field may be NULL)
) ENGINE=InnoDB;


-- Doctors & Specialties (Many-to-Many)

CREATE TABLE specialties (
  specialty_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  description VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE doctors (
  doctor_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  license_number VARCHAR(100) NOT NULL UNIQUE,
  email VARCHAR(150) UNIQUE,
  phone VARCHAR(30),
  bio TEXT,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Junction table: many-to-many between doctors and specialties
CREATE TABLE doctor_specialties (
  doctor_id INT NOT NULL,
  specialty_id INT NOT NULL,
  PRIMARY KEY (doctor_id, specialty_id),
  CONSTRAINT fk_ds_doctor FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ds_specialty FOREIGN KEY (specialty_id) REFERENCES specialties(specialty_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;


-- Rooms (for appointments)

CREATE TABLE rooms (
  room_id INT AUTO_INCREMENT PRIMARY KEY,
  room_number VARCHAR(20) NOT NULL UNIQUE,
  floor VARCHAR(20),
  notes VARCHAR(255)
) ENGINE=InnoDB;


-- Appointments (One-to-Many: patient -> appointments; doctor -> appointments)

CREATE TABLE appointments (
  appointment_id INT AUTO_INCREMENT PRIMARY KEY,
  patient_id INT NOT NULL,
  doctor_id INT NOT NULL,
  room_id INT,
  scheduled_start DATETIME NOT NULL,
  scheduled_end DATETIME NOT NULL,
  status ENUM('Scheduled','Completed','Cancelled','No-Show') NOT NULL DEFAULT 'Scheduled',
  reason VARCHAR(255),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_appt_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_appt_doctor FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_appt_room FOREIGN KEY (room_id) REFERENCES rooms(room_id) ON DELETE SET NULL ON UPDATE CASCADE,
  -- useful index to quickly find appointments for a doctor or patient by date
  INDEX idx_appt_doctor_time (doctor_id, scheduled_start),
  INDEX idx_appt_patient_time (patient_id, scheduled_start)
) ENGINE=InnoDB;


-- Medications & Prescriptions

CREATE TABLE medications (
  medication_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL UNIQUE,
  form VARCHAR(50), -- e.g., tablet, syrup
  description VARCHAR(255)
) ENGINE=InnoDB;

-- Each prescription is tied to an appointment (and thus to a doctor & patient)
CREATE TABLE prescriptions (
  prescription_id INT AUTO_INCREMENT PRIMARY KEY,
  appointment_id INT NOT NULL,
  issued_by_doctor_id INT NOT NULL,
  patient_id INT NOT NULL,
  issued_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  notes TEXT,
  CONSTRAINT fk_rx_appointment FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_rx_doctor FOREIGN KEY (issued_by_doctor_id) REFERENCES doctors(doctor_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_rx_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Many-to-many between prescriptions and medications with dosage instructions
CREATE TABLE prescription_items (
  prescription_item_id INT AUTO_INCREMENT PRIMARY KEY,
  prescription_id INT NOT NULL,
  medication_id INT NOT NULL,
  dosage VARCHAR(100) NOT NULL,  -- e.g., "500 mg", "2 tsp"
  frequency VARCHAR(100) NOT NULL, -- e.g., "twice daily"
  duration VARCHAR(100), -- e.g., "5 days"
  notes VARCHAR(255),
  CONSTRAINT fk_pi_prescription FOREIGN KEY (prescription_id) REFERENCES prescriptions(prescription_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_pi_medication FOREIGN KEY (medication_id) REFERENCES medications(medication_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;


-- Additional optional tables

-- Patient allergies (one patient can have many allergies)
CREATE TABLE allergies (
  allergy_id INT AUTO_INCREMENT PRIMARY KEY,
  patient_id INT NOT NULL,
  allergen VARCHAR(150) NOT NULL,
  reaction VARCHAR(255),
  severity ENUM('Mild','Moderate','Severe') DEFAULT 'Mild',
  CONSTRAINT fk_allergy_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE ON UPDATE CASCADE,
  UNIQUE KEY patient_allergen_unique (patient_id, allergen)
) ENGINE=InnoDB;

-- Audit log for appointment status changes (simple example)
CREATE TABLE appointment_audit (
  audit_id INT AUTO_INCREMENT PRIMARY KEY,
  appointment_id INT NOT NULL,
  changed_by_user_id INT,
  old_status ENUM('Scheduled','Completed','Cancelled','No-Show'),
  new_status ENUM('Scheduled','Completed','Cancelled','No-Show'),
  changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  note VARCHAR(255),
  CONSTRAINT fk_audit_appt FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_audit_user FOREIGN KEY (changed_by_user_id) REFERENCES users(user_id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;
-- End of clinic_db.sql

