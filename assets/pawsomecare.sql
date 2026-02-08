-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 04, 2025 at 06:59 AM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `pawsomecare`
--

-- --------------------------------------------------------

--
-- Table structure for table `care_tasks`
--

CREATE TABLE `care_tasks` (
  `id` int(11) NOT NULL,
  `sitter_id` int(11) DEFAULT NULL,
  `owner_id` int(11) NOT NULL,
  `cat_id` int(11) DEFAULT NULL,
  `task_type` enum('feeding','grooming','medication','other') NOT NULL,
  `status` enum('pending','in_progress','completed') DEFAULT 'pending',
  `task_date` timestamp NOT NULL DEFAULT current_timestamp(),
  `tasks` text DEFAULT NULL,
  `progress` text DEFAULT NULL,
  `task_date_only` date DEFAULT NULL,
  `task_time` varchar(20) DEFAULT NULL,
  `address` varchar(255) DEFAULT NULL,
  `note` text DEFAULT NULL,
  `sitter_note` text DEFAULT NULL,
  `approval_status` enum('waiting','approved','rejected') DEFAULT 'waiting',
  `evidence` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `care_tasks`
--

INSERT INTO `care_tasks` (`id`, `sitter_id`, `owner_id`, `cat_id`, `task_type`, `status`, `task_date`, `tasks`, `progress`, `task_date_only`, `task_time`, `address`, `note`, `sitter_note`, `approval_status`, `evidence`) VALUES
(1, 1, 1, 1, 'feeding', 'in_progress', '2025-11-29 17:44:38', '[\"feed kibble\",\"give medicine\",\"clear litter\"]', NULL, '2025-12-01', '8:30 PM', 'No.56, Taman Angsana', 'kiko need to give med after eat', NULL, 'waiting', NULL),
(2, 1, 1, 3, 'feeding', 'completed', '2025-11-29 18:14:27', '[\"change diapper\",\"feed\"]', '{\"change diapper\":true,\"feed\":true}', '2025-12-03', '9:30 AM', 'No.56, Taman Angsana', '', '', 'approved', NULL),
(3, 1, 1, 3, 'feeding', 'pending', '2025-11-30 03:05:47', '[\"feed\",\"shower\"]', NULL, '2025-11-30', '10:30 AM', 'No.57, Taman Angsana', '', NULL, 'waiting', NULL),
(5, 1, 1, 3, 'feeding', 'pending', '2025-11-30 03:44:25', '[\"feed\"]', NULL, '2025-12-02', '9:30 AM', 'No.46, Taman Anting', '', NULL, 'waiting', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `cat_owner_sitter_assignment`
--

CREATE TABLE `cat_owner_sitter_assignment` (
  `id` int(11) NOT NULL,
  `owner_id` int(11) DEFAULT NULL,
  `sitter_id` int(11) DEFAULT NULL,
  `assigned_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `cat_owner_sitter_assignment`
--

INSERT INTO `cat_owner_sitter_assignment` (`id`, `owner_id`, `sitter_id`, `assigned_at`) VALUES
(2, 1, 1, '2025-11-22 18:50:57');

-- --------------------------------------------------------

--
-- Table structure for table `cat_profiles`
--

CREATE TABLE `cat_profiles` (
  `id` int(11) NOT NULL,
  `owner_id` int(11) DEFAULT NULL,
  `cat_name` varchar(255) NOT NULL,
  `breed` varchar(100) DEFAULT NULL,
  `age` int(11) DEFAULT NULL,
  `medical_history` text DEFAULT NULL,
  `behavior` text DEFAULT NULL,
  `cat_image` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `cat_profiles`
--

INSERT INTO `cat_profiles` (`id`, `owner_id`, `cat_name`, `breed`, `age`, `medical_history`, `behavior`, `cat_image`) VALUES
(1, 1, 'kiko', 'siamese', 3, '', '', NULL),
(3, 1, 'rio', 'bsh', 3, 'none', '', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `cat_sitters`
--

CREATE TABLE `cat_sitters` (
  `id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `full_name` varchar(255) DEFAULT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `email` varchar(255) DEFAULT NULL,
  `ic_number` varchar(20) DEFAULT NULL,
  `experience` text DEFAULT NULL,
  `certification_file` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `cat_sitters`
--

INSERT INTO `cat_sitters` (`id`, `user_id`, `full_name`, `phone`, `email`, `ic_number`, `experience`, `certification_file`) VALUES
(1, 9, 'wuthering waves', '0147778893', 'wuwa@gmail.com', '75665225677', '2 years', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `health_reminders`
--

CREATE TABLE `health_reminders` (
  `id` int(11) NOT NULL,
  `cat_id` int(11) NOT NULL,
  `cat_name` varchar(255) DEFAULT NULL,
  `reminder_type` enum('grooming','medication','vaccination','veterinary') NOT NULL,
  `reminder_date` date DEFAULT NULL,
  `type` varchar(255) DEFAULT NULL,
  `vaccine_name` varchar(255) DEFAULT NULL,
  `veterinary_name` varchar(255) DEFAULT NULL,
  `vet_phone_num` varchar(50) DEFAULT NULL,
  `details` text DEFAULT NULL,
  `notes` text DEFAULT NULL,
  `dosage` varchar(100) DEFAULT NULL,
  `unit` varchar(50) DEFAULT NULL,
  `frequency` varchar(100) DEFAULT NULL,
  `side_effects` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `health_reminders`
--

INSERT INTO `health_reminders` (`id`, `cat_id`, `cat_name`, `reminder_type`, `reminder_date`, `type`, `vaccine_name`, `veterinary_name`, `vet_phone_num`, `details`, `notes`, `dosage`, `unit`, `frequency`, `side_effects`, `created_at`) VALUES
(1, 1, NULL, 'medication', '2025-11-22', NULL, NULL, NULL, NULL, 'Amoxicillin ', '', '1', 'tablet', 'Twice per day', 'none', '2025-11-22 18:13:18'),
(2, 0, 'kiko', 'veterinary', '2025-11-22', 'fungus ', NULL, 'klinik haiwan changlun ', '0146876687', 'changlun ', '', NULL, NULL, NULL, NULL, '2025-11-22 18:14:05'),
(3, 1, 'kiko', 'vaccination', '2025-11-24', NULL, 'rabies', 'klinik haiwan changlun ', '0134599788', NULL, 'Address: changlun \nNote: \n', NULL, NULL, NULL, NULL, '2025-11-22 18:14:59'),
(4, 1, 'kiko', 'grooming', '2025-11-22', 'Bath', NULL, NULL, NULL, 'shampoo ', '', NULL, NULL, NULL, NULL, '2025-11-22 18:19:26');

-- --------------------------------------------------------

--
-- Table structure for table `task_evidence`
--

CREATE TABLE `task_evidence` (
  `id` int(11) NOT NULL,
  `task_id` int(11) DEFAULT NULL,
  `media_url` varchar(255) NOT NULL,
  `media_type` enum('image','video') NOT NULL,
  `uploaded_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` int(11) NOT NULL,
  `username` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `phone` varchar(15) DEFAULT NULL,
  `password` varchar(255) NOT NULL,
  `role` enum('cat_owner','cat_sitter') NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`id`, `username`, `email`, `phone`, `password`, `role`, `created_at`) VALUES
(1, 'salmi', 'salmi@gmail.com', '0148527568', '$2y$10$3QM59wUenvnJbN4tauFm..3ikuChS/obTrcsFwcbA/NRRKTrlAr4S', 'cat_owner', '2025-11-22 17:00:36'),
(9, 'wuwa', 'wuwa@gmail.com', '0147778893', '$2y$10$FJ3QWIl9ysuDjsCqNflpXeIs6DlfhH7gxXZbfpOVy3JchcB26fiUe', 'cat_sitter', '2025-11-22 18:49:52');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `care_tasks`
--
ALTER TABLE `care_tasks`
  ADD PRIMARY KEY (`id`),
  ADD KEY `sitter_id` (`sitter_id`),
  ADD KEY `cat_id` (`cat_id`);

--
-- Indexes for table `cat_owner_sitter_assignment`
--
ALTER TABLE `cat_owner_sitter_assignment`
  ADD PRIMARY KEY (`id`),
  ADD KEY `owner_id` (`owner_id`),
  ADD KEY `sitter_id` (`sitter_id`);

--
-- Indexes for table `cat_profiles`
--
ALTER TABLE `cat_profiles`
  ADD PRIMARY KEY (`id`),
  ADD KEY `owner_id` (`owner_id`);

--
-- Indexes for table `cat_sitters`
--
ALTER TABLE `cat_sitters`
  ADD PRIMARY KEY (`id`),
  ADD KEY `user_id` (`user_id`);

--
-- Indexes for table `health_reminders`
--
ALTER TABLE `health_reminders`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `task_evidence`
--
ALTER TABLE `task_evidence`
  ADD PRIMARY KEY (`id`),
  ADD KEY `task_id` (`task_id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `care_tasks`
--
ALTER TABLE `care_tasks`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `cat_owner_sitter_assignment`
--
ALTER TABLE `cat_owner_sitter_assignment`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `cat_profiles`
--
ALTER TABLE `cat_profiles`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `cat_sitters`
--
ALTER TABLE `cat_sitters`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `health_reminders`
--
ALTER TABLE `health_reminders`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `task_evidence`
--
ALTER TABLE `task_evidence`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `care_tasks`
--
ALTER TABLE `care_tasks`
  ADD CONSTRAINT `care_tasks_ibfk_1` FOREIGN KEY (`sitter_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `care_tasks_ibfk_2` FOREIGN KEY (`cat_id`) REFERENCES `cat_profiles` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `cat_owner_sitter_assignment`
--
ALTER TABLE `cat_owner_sitter_assignment`
  ADD CONSTRAINT `cat_owner_sitter_assignment_ibfk_1` FOREIGN KEY (`owner_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `cat_owner_sitter_assignment_ibfk_2` FOREIGN KEY (`sitter_id`) REFERENCES `cat_sitters` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `cat_profiles`
--
ALTER TABLE `cat_profiles`
  ADD CONSTRAINT `cat_profiles_ibfk_1` FOREIGN KEY (`owner_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `cat_sitters`
--
ALTER TABLE `cat_sitters`
  ADD CONSTRAINT `cat_sitters_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `task_evidence`
--
ALTER TABLE `task_evidence`
  ADD CONSTRAINT `task_evidence_ibfk_1` FOREIGN KEY (`task_id`) REFERENCES `care_tasks` (`id`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
