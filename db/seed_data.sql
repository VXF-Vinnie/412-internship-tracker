-- Sample data. Contacts now belong to a student.

INSERT INTO student (name, email, password) VALUES
('Maya Patel', 'maya.patel@asu.edu', 'hashed_password_1'),
('Jordan Lee', 'jordan.lee@asu.edu', 'hashed_password_2'),
('Alex Garcia', 'alex.garcia@asu.edu', 'hashed_password_3'),
('Sofia Martinez', 'sofia.martinez@asu.edu', 'hashed_password_4');

INSERT INTO company (name, industry, location, website) VALUES
('Microsoft', 'Technology', 'Redmond, WA', 'https://www.microsoft.com'),
('Amazon', 'Technology', 'Seattle, WA', 'https://www.amazon.com'),
('Intuit', 'Financial Technology', 'Mountain View, CA', 'https://www.intuit.com'),
('Adobe', 'Software', 'San Jose, CA', 'https://www.adobe.com'),
('PayPal', 'Financial Technology', 'San Jose, CA', 'https://www.paypal.com');

INSERT INTO position (job_title, location, job_description, application_deadline, company_id) VALUES
('Software Engineer Intern', 'Redmond, WA', 'Software engineering internship.', '2027-01-15', 1),
('Software Development Engineer Intern', 'Seattle, WA', 'Software development internship.', '2027-01-20', 2),
('Software Engineer Intern', 'Mountain View, CA', 'Software engineering internship.', '2027-02-01', 3),
('Software Engineer Intern', 'San Jose, CA', 'Software engineering internship.', '2027-02-10', 4),
('Backend Engineer Intern', 'San Jose, CA', 'Backend engineering internship.', '2027-02-15', 5),
('Data Engineer Intern', 'Seattle, WA', 'Data engineering internship.', '2027-02-20', 2);

INSERT INTO application (application_date, status, notes, student_id, position_id) VALUES
('2026-10-01', 'Applied', 'Application submitted online.', 1, 1),
('2026-10-05', 'Interviewing', 'Completed recruiter screening.', 1, 3),
('2026-10-08', 'Applied', 'Application submitted through careers page.', 2, 2),
('2026-10-12', 'Considering Application', 'Preparing resume and cover letter.', 2, 4),
('2026-10-15', 'Interviewing', 'Technical interview scheduled.', 3, 5),
('2026-10-18', 'Rejected', 'Received final decision.', 3, 1),
('2026-10-20', 'Applied', 'Application submitted online.', 4, 6),
('2026-10-22', 'Offer', 'Received internship offer.', 4, 4);

INSERT INTO interview (date_time, type, stage, notes, application_id) VALUES
('2026-11-10 10:00:00', 'Virtual', 'Recruiter Screen', 'Initial recruiter interview.', 2),
('2026-11-12 14:30:00', 'Virtual', 'Technical', 'Technical coding interview.', 5),
('2026-11-15 09:00:00', 'Virtual', 'Technical', 'Second technical interview.', 2),
('2026-11-18 13:00:00', 'On-site', 'Final', 'Final round interview.', 5);

INSERT INTO contact (name, job_title, email, phone, company_id, student_id) VALUES
('Emily Chen', 'Technical Recruiter', 'emily.chen@microsoft.com', '555-0101', 1, 1),
('Daniel Kim', 'University Recruiter', 'daniel.kim@amazon.com', '555-0102', 2, 2),
('Rachel Smith', 'Recruiter', 'rachel.smith@intuit.com', '555-0103', 3, 1),
('Michael Brown', 'University Recruiter', 'michael.brown@adobe.com', '555-0104', 4, 2),
('Sarah Wilson', 'Technical Recruiter', 'sarah.wilson@paypal.com', '555-0105', 5, 3);

-- attach a few contacts to applications
UPDATE application SET contact_id = 1 WHERE application_id = 1;
UPDATE application SET contact_id = 3 WHERE application_id = 2;
UPDATE application SET contact_id = 2 WHERE application_id = 3;
