(ns hello.core)

(defn greet [who]
  (str "hello, " who))

(defn -main [& _]
  (println (greet "clojure")))
