from pymongo import MongoClient
from datetime import datetime, timedelta, timezone
import requests
import time

# Connexion a MongoDB
mongo = MongoClient("mongodb://127.0.0.1:27018")
db = mongo["olistdb"]
cache = db["recherches"]

# Expiration automatique
cache.create_index("expiration", expireAfterSeconds=0)

# Adresse du service ORDS
url = "http://localhost:8080/ords/hrrest"


def rechercher_client(id_client):
    debut = time.perf_counter()
    maintenant = datetime.now(timezone.utc)

    document = cache.find_one({
        "_id": id_client,
        "expiration": {"$gt": maintenant}
    })

    if document is not None:
        resultat = document["resultat"]
        print("CACHE HIT")

    else:
        reponse = requests.get(
            url + "/recherche/client/" + str(id_client)
        )
        reponse.raise_for_status()
        resultat = reponse.json()

        cache.replace_one(
            {"_id": id_client},
            {
                "_id": id_client,
                "resultat": resultat,
                "expiration": datetime.now(timezone.utc)
                              + timedelta(seconds=60)
            },
            upsert=True
        )

        print("CACHE MISS")

    duree = (time.perf_counter() - debut) * 1000

    print(resultat)
    print("Temps de reponse :", round(duree, 2), "ms")


def modifier_vendeur(id_vendeur, code_postal):
    reponse = requests.post(
        url + "/vendeur/modifier",
        json={
            "IdVendeur": id_vendeur,
            "CodePostal": code_postal
        }
    )

    print(reponse.text)

    if reponse.status_code == 200:
        cache.delete_many({})
        print("Cache vide")


while True:
    print("\n--- OLIST DB ---")
    print("1. Rechercher un client")
    print("2. Modifier un vendeur")
    print("3. Quitter")

    choix = input("Votre choix : ")

    if choix == "1":
        id_client = int(input("Id du client : "))
        rechercher_client(id_client)

    elif choix == "2":
        id_vendeur = int(input("Id du vendeur : "))
        code_postal = input("Nouveau code postal : ")
        modifier_vendeur(id_vendeur, code_postal)

    elif choix == "3":
        break