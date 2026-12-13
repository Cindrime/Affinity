# Nomi comuni e filtro del nickname

Ho passato 200 nomi distinti alla [funzione di controllo](../eco/filtro_nick_5a.js#L4-L9) con il [catalogo predefinito](../eco/filtro_nick_5a.json). Nessun falso positivo. Alcuni nomi ricorrono in più lingue. Il campione è costruito a mano con grafia adatta al nickname, senza accenti. Non misura la frequenza nella popolazione né le altre regole di registrazione.

Manteniamo la corrispondenza sulla parola intera. Prima di aggiungere un termine alla lista breve, ripetiamo il confronto anche con le varianti dei nomi seguite da cifre, che il filtro rimuove.

|Lingua|Campione|Respinti|
|---|---|---|
|it|Anna, Giulia, Martina, Chiara, Sofia, Francesca, Maria, Paola, Laura, Elena, Greta, Sara, Alice, Giorgia, Rosa, Aurora, Carla, Lucia, Giada, Marco, Matteo, Giorgio, Luca, Lorenzo, Alberto, Paolo, Giovanni, Andrea, Gabriele, Simone, Pietro, Davide, Federico, Stefano, Fabio, Carlo, Enrico, Vittorio, Elisabetta, Beatrice, Valeria, Alessandro, Domenico, Franco, Riccardo|0|
|en|John, James, Jack, Oliver, Harry, Charlie, Edward, George, Thomas, William, Michael, Jacob, Daniel, Henry, Mason, Ethan, Noah, Liam, Emily, Ava, Olivia, Lily, Amelia, Charlotte, Grace, Hannah, Ella, Isabella, Chloe, Lucy, Abigail, Jessica, Daisy|0|
|es|Carmen, Isabel, Ana, Marta, Alicia, Cristina, Julia, Alba, Irene, Marina, Teresa, Nuria, Pilar, Rocio, Claudia, Raquel, Ines, Natalia, Javier, Alonso, Miguel, Diego, Pablo, Rafael, Carlos, Jose, Luis, Manuel, Alejandro, Antonio, Sergio, Mario, Raul|0|
|fr|Jules, Lucas, Hugo, Louis, Gabriel, Arthur, Paul, Leo, Nathan, Maxime, Victor, Antoine, Pierre, Nicolas, Adrien, Clement, Theo, Louise, Jade, Emma, Camille, Manon, Marie, Juliette, Nina, Elise, Sarah, Lea, Chloe, Margot, Jeanne, Lucie, Alice|0|
|de|Hans, Lukas, Maximilian, Leon, Jonas, Felix, Ben, Elias, Emil, Finn, Anton, Moritz, Alexander, Jan, Erik, Tim, Niklas, Mia, Hanna, Lina, Emilia, Mila, Leni, Frieda, Ida, Paula, Lena, Clara, Johanna, Luisa, Sophie, Laura|0|
|pt-BR|Joao, Pedro, Davi, Arthur, Bernardo, Heitor, Miguel, Gabriel, Lucas, Matheus, Henrique, Rafael, Gustavo, Bruno, Thiago, Felipe, Caio, Beatriz, Larissa, Juliana, Leticia, Amanda, Vanessa, Camila, Vitoria, Mariana, Luana, Bianca, Fernanda, Yasmin, Eduarda, Rafaela|0|
