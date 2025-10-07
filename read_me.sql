

--- Triggers
CREATE TABLE 'date_table'(
'id' INT NOT NULL AUTO_INCREMENT,
'date_' DATE,
PRIMARY KEY ('id')
);

CREATE TRIGGER date_day1
AFTER INSERT ON fact_sales FOR EACH ROW 
INSERT INTO date_table (date_)
VALUES (CURRENT_DATE());

--- Autorisation utilisateur
ALTER VIEW edd_sdv.customers_view
ALTER COLUMN email ADD MASKED WITH (FUNCTION = 'email()');

CREATE OR REPLACE VIEW customers_view_masked AS
SELECT 
    id_customer,first_name,last_name,
    CONCAT(LEFT(email, 1), '***', SUBSTRING(email, LOCATE('@', email))) AS email,
    country,signup_date
FROM customers;

REVOKE ALL PRIVILEGES ON *.* FROM 'Analyste'@'%'; 
REVOKE GRANT OPTION ON *.* FROM 'Analyste'@'%'; 
GRANT SELECT, SHOW DATABASES, CREATE TEMPORARY TABLES, SHOW VIEW ON *.* TO 'Analyste'@'%' REQUIRE NONE WITH MAX_QUERIES_PER_HOUR 0 MAX_CONNECTIONS_PER_HOUR 0 MAX_UPDATES_PER_HOUR 0 MAX_USER_CONNECTIONS 0; 

REVOKE SELECT ON customers FROM 'Analyste'@'%';
GRANT SELECT ON customers_view_masked TO 'Analyste'@'%';

---KPI

--| CA_mensuel                      | Total des ventes par mois                    | **orders**                    |
DROP TABLE KPI_CA_Nbvente;

CREATE VIEW KPI_CA_Nbvente AS
SELECT LEFT(order_date, 7) AS mois, SUM(total_amount) AS chiffre_affaires, COUNT(id_order) AS 'Total des ventes', 
FROM orders
GROUP BY mois
ORDER BY mois;

--| Top_5_produits_les_plus_vendus  | Produits avec le plus de quantité vendue     | **order_items**, **products** |
CREATE VIEW Top_5_produits_les_plus_vendus AS
SELECT
    p.id_product AS product_id,
    p.name,
    SUM(oi.quantity) AS total_quantite_vendue,
    SUM(oi.quantity * oi.unit_price) AS total_ventes
FROM order_items oi
JOIN products p ON oi.id_product = p.id_product
GROUP BY p.id_product, p.name
ORDER BY total_quantite_vendue DESC
LIMIT 5;

--| Panier_moyen                    | Montant moyen par commande                   | **order_items** 

DROP TABLE KPI_nbprodavg_montantavg;
CREATE VIEW KPI_nbprodavg_montantavg AS
SELECT SUM(total_amount) / COUNT(DISTINCT oi.id_order) AS 'Panier moyen', LEFT(order_date, 7) AS mois
FROM order_items oi
JOIN orders o ON o.id_order = oi.id_order
GROUP BY mois

--| Nouveaux_clients_par_mois       | Nombre de clients inscrits chaque mois       | **customers**                 |


CREATE VIEW Inscriptions_mensuelles AS
SELECT
    YEAR(signup_date) AS annee,
    MONTH(signup_date) AS mois,
    LEFT(order_date, 7) AS mois2,
    COUNT(*) AS nombre_inscriptions
FROM customers
GROUP BY YEAR(signup_date), MONTH(signup_date)
ORDER BY mois2;

--| Taux_de_fidelisation            | % de clients ayant passé plus d’une commande | **customers**, **orders**     |

CREATE VIEW Taux_de_fidelisation AS
SELECT
    ROUND(
        (COUNT(DISTINCT CASE WHEN o.nb_commandes > 1 THEN c.id_customer END)
        / COUNT(DISTINCT c.id_customer)) * 100,
        2
    ) AS taux_fidelisation_pourcent
FROM customers c
LEFT JOIN (
    SELECT id_customer, COUNT(*) AS nb_commandes
    FROM orders
    GROUP BY id_customer
) o ON c.id_customer = o.id_customer;
 

-- MEILLEUR localisation


