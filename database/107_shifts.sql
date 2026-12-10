-- =====================================================
-- 107: نظام الورديات (Shifts Management)
-- =====================================================
SET NAMES utf8mb4;

-- جدول الورديات الأساسية
CREATE TABLE IF NOT EXISTS shifts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(120) NOT NULL COMMENT 'اسم الوردية',
    start_time TIME NOT NULL COMMENT 'وقت البدء',
    end_time TIME NOT NULL COMMENT 'وقت الانتهاء',
    is_active TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ربط الموظف بوردية افتراضية
ALTER TABLE employees ADD COLUMN shift_id INT NULL COMMENT 'الوردية الافتراضية' AFTER work_end_time,
    ADD CONSTRAINT fk_employees_shift FOREIGN KEY (shift_id) REFERENCES shifts(id) ON DELETE SET NULL;

-- جدول الورديات الخاصة بيوم محدد (override)
CREATE TABLE IF NOT EXISTS employee_shifts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    shift_date DATE NOT NULL COMMENT 'اليوم المحدد',
    shift_id INT NOT NULL COMMENT 'الوردية المطلوبة لهذا اليوم',
    created_by INT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_emp_date (employee_id, shift_date),
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (shift_id) REFERENCES shifts(id) ON DELETE CASCADE,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_emp_date (employee_id, shift_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- إضافة حقول حساب التأخير والإضافي في الحضور
ALTER TABLE attendance
    ADD COLUMN late_minutes INT DEFAULT 0 COMMENT 'دقائق التأخير عن بدء الوردية',
    ADD COLUMN early_minutes INT DEFAULT 0 COMMENT 'دقائق الخروج المبكر',
    ADD COLUMN overtime_minutes INT DEFAULT 0 COMMENT 'دقائق العمل الإضافي';

-- قالب طلب تغيير وردية ليوم محدد
INSERT IGNORE INTO approval_templates (
    code, name, description, icon, fields_json, amount_field, is_active, created_by
) VALUES (
    'hr_shift_change',
    'طلب تغيير وردية ليوم محدد',
    'تمكين الموظف من طلب تغيير ورديته ليوم محدد، وعرض الطلب على المدير المباشر',
    '🕒',
    '[{"name":"employee_id","type":"number","label":"الموظف","required":true},
      {"name":"employee_name","type":"text","label":"اسم الموظف","required":true},
      {"name":"shift_id","type":"number","label":"الوردية الجديدة","required":true},
      {"name":"shift_name","type":"text","label":"اسم الوردية","required":true},
      {"name":"shift_date","type":"date","label":"تاريخ اليوم","required":true},
      {"name":"reason","type":"textarea","label":"السبب","required":false}]',
    NULL,
    1,
    NULL
);

SET @tpl_id = (SELECT id FROM approval_templates WHERE code = 'hr_shift_change' LIMIT 1);

-- خطوة موافقة المدير المباشر
INSERT IGNORE INTO approval_steps (
    template_id, step_order, title, description, approver_type,
    can_return_for_edit, is_final, step_type, required_count, notify_channels
) VALUES (
    @tpl_id, 1,
    'موافقة المدير المباشر',
    'موافقة المدير المباشر على تغيير وردية الموظف',
    'direct_manager',
    1, 1, 'sequential', 1,
    '{"push":1,"email":0,"whatsapp":0}'
);

-- السماح لجميع الأدوار بإنشاء هذا الطلب
INSERT IGNORE INTO template_allowed_roles (template_id, role_id, can_create, can_view_all)
SELECT @tpl_id, id, 1, 0 FROM roles;
