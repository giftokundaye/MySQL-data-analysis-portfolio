-- data cleaning 

select * 
from menu_items ;

select *
from order_details ;

CREATE TABLE `menu_items_staging` (
  `menu_item_id` smallint NOT NULL,
  `item_name` varchar(45) DEFAULT NULL,
  `category` varchar(45) DEFAULT NULL,
  `price` decimal(5,2) DEFAULT NULL,
  PRIMARY KEY (`menu_item_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `order_details_staging` (
  `order_details_id` smallint NOT NULL,
  `order_id` smallint NOT NULL,
  `order_date` date DEFAULT NULL,
  `order_time` time DEFAULT NULL,
  `item_id` smallint DEFAULT NULL,
  PRIMARY KEY (`order_details_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

select * 
from menu_items_staging ;

insert into menu_items_staging
select *
from menu_items ;

select *
from order_details_staging ;

insert into  order_details_staging
select * 
from order_details ;
