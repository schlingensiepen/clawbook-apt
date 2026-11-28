within ;
model Heizung "Heizungsanlage aus der Modelica-Standardbibliothek, mit der Einstellung, die OpenModelica dafür braucht"
  // Modelica.Fluid.Examples.HeatingSystem, unverändert. OpenModelica 1.27
  // findet mit seiner Standardeinstellung keinen Anfangszustand ("Iteration
  // variable m_flow is inf or nan"). Mit der Übersetzungsoption
  // --tearingHeuristic=MC2 gelingt die Initialisierung. Die Annotation unten
  // setzt die Option für dieses Modell, in OMEdit ebenso wie in omc und
  // OMPython.
  extends Modelica.Fluid.Examples.HeatingSystem;
  annotation (
    uses(Modelica(version="4.1.0")),
    experiment(StopTime=6000),
    __OpenModelica_commandLineOptions="--tearingHeuristic=MC2");
end Heizung;
