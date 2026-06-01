# train_sentiment.py

import pandas as pd
import pickle
import re

from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import Pipeline
from sklearn.metrics import accuracy_score, classification_report

print("Loading local CSV dataset...")

# =========================
# Load CSV files
# =========================
train_df = pd.read_csv("UIT-VSFC_train.csv")
valid_df = pd.read_csv("UIT-VSFC_valid.csv")
test_df  = pd.read_csv("UIT-VSFC_test.csv")

print("Train size:", len(train_df))
print("Valid size:", len(valid_df))
print("Test size :", len(test_df))

print("Train columns:", train_df.columns.tolist())
print("Test columns :", test_df.columns.tolist())


# =========================
# Text preprocessing
# =========================
def preprocess(text):
    text = str(text).lower()
    text = re.sub(
        r"[^a-zàáạảãâầấậẩẫăằắặẳẵ"
        r"èéẹẻẽêềếệểễ"
        r"ìíịỉĩ"
        r"òóọỏõôồốộổỗơờớợởỡ"
        r"ùúụủũưừứựửữ"
        r"ỳýỵỷỹđ\s]",
        " ",
        text
    )
    text = re.sub(r"\s+", " ", text).strip()
    return text


# =========================
# Prepare data
# =========================
X_train = train_df["text"].apply(preprocess)
y_train = train_df["label"]

X_test  = test_df["text"].apply(preprocess)
y_test  = test_df["label"]


# =========================
# Build ML pipeline (3-class)
# =========================
model = Pipeline([
    ("tfidf", TfidfVectorizer(
        ngram_range=(1, 2),
        max_features=5000
    )),
    ("clf", LogisticRegression(
        max_iter=1000,
        multi_class="auto",
        solver="lbfgs"
    ))
])

print("Training model...")
model.fit(X_train, y_train)

# =========================
# Evaluation
# =========================
y_pred = model.predict(X_test)

print("Accuracy:", accuracy_score(y_test, y_pred))
print("\nClassification Report:")
print(classification_report(y_test, y_pred))

# =========================
# Save model
# =========================
with open("sentiment_model.pkl", "wb") as f:
    pickle.dump(model, f)

print("Model saved as sentiment_model.pkl")