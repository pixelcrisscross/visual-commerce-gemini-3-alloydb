import os
from google.cloud.alloydbconnector import Connector
from google import genai
from google.genai.types import EmbedContentConfig

connector = Connector()

def get_connection():
    project = os.getenv("GOOGLE_CLOUD_PROJECT")
    region = os.getenv("ALLOYDB_REGION")
    cluster = os.getenv("ALLOYDB_CLUSTER")
    instance = os.getenv("ALLOYDB_INSTANCE")

    inst_uri = f"projects/{project}/locations/{region}/clusters/{cluster}/instances/{instance}"

    return connector.connect(
        inst_uri,
        "pg8000",
        user="postgres",
        password=os.getenv("DB_PASS"),
        db="postgres",
        ip_type="PUBLIC"
    )

def generate_embedding(text):
    client = genai.Client(vertexai=True,
                          project=os.getenv("GOOGLE_CLOUD_PROJECT"),
                          location="us-central1")

    response = client.models.embed_content(
        model="text-embedding-005",
        contents=[text],
        config=EmbedContentConfig(task_type="RETRIEVAL_QUERY", output_dimensionality=768)
    )

    return response.embeddings[0].values

def search_medical_cases(query):
    embedding = generate_embedding(query)
    embedding_str = str(embedding)

    conn = get_connection()
    cursor = conn.cursor()

    sql = """
    SELECT diagnosis, recommended_action,
           (case_embedding <=> %s::vector) as distance
    FROM medical_cases
    ORDER BY case_embedding <=> %s::vector
    LIMIT 1;
    """

    cursor.execute(sql, (embedding_str, embedding_str))
    result = cursor.fetchone()

    conn.close()

    if result:
        diagnosis, action, distance = result
        confidence = round((1 - distance) * 100, 2)

        return {
            "diagnosis": diagnosis,
            "action": action,
            "confidence": f"{confidence}%"
        }

    return {"error": "No match found"}