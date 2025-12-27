using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class kertasbingo : MonoBehaviour
{
    public Transform[] pos;
    private randomNumber rn;
    public GameObject redbutton;
    public int countbutton;

    // Start is called before the first frame update
    void Start()
    {
        rn = FindObjectOfType<randomNumber>();
    }

    public void spawnred(int num)
    {
        GameObject newred = Instantiate(redbutton, pos[num].position, Quaternion.identity);
        countbutton += 1;
    }
}
