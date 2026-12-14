"""Contramodelo experimental, no contrato ni interfaz aprobados."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main():
    # Dos mundos tienen proyecciones actuales iguales, pero su procedencia
    # hipotética difiere. No son trazas nativas ni requisitos adjudicados.
    worlds = [
        {'id': 'retry', 'owner': 'A', 'generation': 8,
         'payload': True, 'url': 'B', 'observation': 'o1',
         'publication': 'p1', 'read_publication': 'p1', 'prior': ['o1']},
        {'id': 'new-equal', 'owner': 'A', 'generation': 8,
         'payload': True, 'url': 'B', 'observation': 'o2',
         'publication': 'p2', 'read_publication': 'p2', 'prior': ['o1']},
        {'id': 'mixed-read', 'owner': 'A', 'generation': 8,
         'payload': True, 'url': 'B', 'observation': 'o3',
         'publication': 'p2', 'read_publication': 'p3', 'prior': ['o1']},
    ]
    observed = [(w['owner'], w['generation'], w['payload'], w['url'])
                for w in worlds]
    assert len(set(observed)) == 1
    rows = [{'id': w['id'], 'same_projection': True,
             'repeated_observation': w['observation'] in w['prior'],
             'coherent_publication': w['publication'] == w['read_publication']}
            for w in worlds]
    assert [(r['repeated_observation'], r['coherent_publication'])
            for r in rows] == [(True, True), (False, True), (False, False)]
    # La aceptación de una observación no implica finalización del efecto.
    effects = [{'id': 'pending', 'admitted': True, 'completed': False},
               {'id': 'confirmed', 'admitted': True, 'completed': True}]
    assert effects[0]['admitted'] == effects[1]['admitted']
    assert effects[0]['completed'] != effects[1]['completed']
    result = {'id': 'SEM-MODEL-01', 'status': 'PASS_MODEL_ONLY',
              'obligations': ['SEM-01', 'SEM-02', 'SEM-04', 'SEM-05'],
              'worlds': worlds, 'observations': rows, 'effects': effects,
              'conclusion': 'La proyección común no distingue repetición, '
                            'observación nueva ni mezcla de publicación. '
                            'Los tokens son testigos hipotéticos, no una API.',
              'limits': 'No prescribe aceptar/rechazar; no prueba que exista '
                        'un token nativo, causalidad, atomicidad ni entrega.'}
    (HERE / 'model-result.json').write_text(json.dumps(result, indent=2,
                                                     ensure_ascii=False) + '\n')


if __name__ == '__main__':
    main()
