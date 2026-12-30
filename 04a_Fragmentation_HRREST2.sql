CREATE INDEX IDX_Client_CodePostal ON Client (CodePostal);

CREATE INDEX IDX_Vendeur_CodePostal ON Vendeur (CodePostal);

CREATE INDEX IDX_Commande_Client ON Commande (IdClient);

CREATE INDEX IDX_Commande_Vendeur ON Commande (IdVendeur);

CREATE INDEX IDX_Ligne_Produit ON Ligne_Commande (IdProduit);
